import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/admin_review_repository.dart';
import 'package:yakri_patient/domain/models/admin_review.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_review_list_screen.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_review_detail_screen.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_evidence_screen.dart';
import 'package:yakri_patient/ui/features/admin/view_models/admin_review_view_model.dart';
import 'package:yakri_patient/ui/features/admin/view_models/admin_review_detail_view_model.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_account_gate.dart';

import 'staff_account_test.dart' show FakeStaff;
import 'support/fakes.dart';

AdminApplication application({bool complete = true, ReviewStatus status = ReviewStatus.pending}) =>
    AdminApplication(
      id: 'fixture',
      pharmacyName: '검토용 약국',
      address: '테스트 약국 주소',
      status: status,
      licenseLast4: '1234',
      version: 7,
      evidenceComplete: complete,
      createdAt: DateTime(2026, 10, 9),
      businessVerifiedAt: DateTime(2026, 10, 9),
    );

class FakeAdminReview implements AdminReviewRepository {
  bool permitted = true, deniedOnSubmit = false;
  int lists = 0, proofReads = 0, submissions = 0;
  AdminDecision? decision;
  AdminApplication? sent;
  String? note;
  List<AdminApplication> rows = [application()];
  Completer<List<AdminApplication>>? pendingList;
  Completer<AdminProof>? pendingProof;
  Completer<void>? pendingSubmit;
  @override
  Future<bool> allowed() async => permitted;
  @override
  Future<List<AdminApplication>> applications() async {
    lists++;
    return pendingList?.future ?? rows;
  }

  @override
  Future<AdminProof> proof(String id) async {
    proofReads++;
    return pendingProof?.future ??
        const AdminProof(
          applicantName: '검토용 신청자',
          licenseNumber: '00001234',
          licensePath: 'fake-license.png',
          affiliationPath: 'fake-affiliation.png',
        );
  }

  @override
  Future<AdminEvidence> evidence(String path) async => AdminEvidence(
    bytes: base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
    ),
    isPdf: false,
  );
  @override
  Future<void> review(
    AdminApplication row,
    AdminDecision d,
    String value, {
    required bool licenseVerified,
    required bool identityVerified,
    required bool affiliationVerified,
  }) async {
    if (deniedOnSubmit) throw const AdminReviewException('권한 변경', accessDenied: true);
    submissions++;
    decision = d;
    sent = row;
    note = value;
    await pendingSubmit?.future;
  }
}

class NativeStaff extends FakeStaff implements AdminReviewProvider {
  NativeStaff() {
    admin = true;
  }
  final reviews = FakeAdminReview();
  @override
  AdminReviewRepository get adminReviews => reviews;
}

Future<void> reach(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 160, scrollable: find.byType(Scrollable).first);
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
}

void main() {
  test('denied administrator never fetches private application list', () async {
    final repo = FakeAdminReview()..permitted = false;
    final model = AdminReviewViewModel(repo);
    await model.load();
    expect(model.denied, isTrue);
    expect(repo.lists, 0);
    expect(model.rows, isEmpty);
    model.dispose();
  });
  test('late list fetch cannot refill a hidden view', () async {
    final repo = FakeAdminReview()..pendingList = Completer();
    final model = AdminReviewViewModel(repo);
    final future = model.load();
    await Future<void>.delayed(Duration.zero);
    model.hide();
    repo.pendingList!.complete([application()]);
    await future;
    expect(model.rows, isEmpty);
    model.dispose();
  });
  test('late proof cannot reappear after app pause', () async {
    final repo = FakeAdminReview()..pendingProof = Completer();
    final model = AdminReviewDetailViewModel(repo, application());
    final future = model.reveal();
    model.pause();
    repo.pendingProof!.complete(
      const AdminProof(applicantName: 'private', licenseNumber: 'secret'),
    );
    await future;
    expect(model.proof, isNull);
    expect(model.paused, isTrue);
    model.dispose();
  });
  test('in-flight approval remains single even after lifecycle pause and resume', () async {
    final repo = FakeAdminReview()..pendingSubmit = Completer();
    final model = AdminReviewDetailViewModel(repo, application());
    for (var i = 0; i < 3; i++) {
      model.check(i, true);
    }
    final future = model.submit(AdminDecision.approve, '공식 자료 확인 완료');
    model.pause();
    await model.resume();
    for (var i = 0; i < 3; i++) {
      model.check(i, true);
    }
    expect(await model.submit(AdminDecision.approve, '다시 승인 시도'), isFalse);
    expect(repo.submissions, 1);
    repo.pendingSubmit!.complete();
    await future;
    model.dispose();
  });
  testWidgets('operator review button opens native application list', (tester) async {
    final staff = NativeStaff();
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: StaffAccountGate(
          repository: staff,
          authRepository: FakeAuthRepository(signedIn: true),
          agreementRepository: FakeAgreementRepository(),
          child: const Text('일반 홈'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.text('약국 가입 검토 열기');
    await reach(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('약국 가입 검토'), findsOneWidget);
    expect(find.text('검토용 약국'), findsOneWidget);
    expect(staff.reviews.lists, greaterThan(0));
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('approval requires evidence, three checks, note and explicit confirmation', (
    tester,
  ) async {
    final repo = FakeAdminReview();
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.dark,
        home: AdminReviewDetailScreen(repository: repo, application: application()),
      ),
    );
    await tester.pumpAndSettle();
    final approve = find.byKey(const Key('admin-approve'));
    await tester.scrollUntilVisible(approve, 250, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(approve).onPressed, isNull);
    await tester.drag(find.byType(ListView), const Offset(0, 1200));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      final box = find.byKey(ValueKey('admin-check-$i'));
      await reach(tester, box);
      await tester.tap(box);
      await tester.pump();
    }
    await reach(tester, find.byKey(const Key('admin-review-note')));
    await tester.enterText(find.byKey(const Key('admin-review-note')), '공식 자료와 본인 소속 확인');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(approve), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(approve);
    await tester.pumpAndSettle();
    expect(repo.submissions, 0);
    expect(find.text('승인 결과를 저장할까요?'), findsOneWidget);
    await tester.tap(find.text('승인'));
    await tester.pumpAndSettle();
    expect(repo.submissions, 1);
    expect(repo.sent!.version, 7);
    expect(repo.decision, AdminDecision.approve);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('incomplete evidence cannot be approved', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AdminReviewDetailScreen(
          repository: FakeAdminReview(),
          application: application(complete: false),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      final box = find.byKey(ValueKey('admin-check-$i'));
      await reach(tester, box);
      await tester.tap(box);
      await tester.pump();
    }
    await reach(tester, find.byKey(const Key('admin-review-note')));
    await tester.enterText(find.byKey(const Key('admin-review-note')), '검토 메모 작성');
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byKey(const Key('admin-approve'))).onPressed, isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('proof is hidden after 55 seconds', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AdminReviewDetailScreen(repository: FakeAdminReview(), application: application()),
      ),
    );
    await tester.pumpAndSettle();
    final reveal = find.byKey(const Key('admin-reveal-proof'));
    await Scrollable.ensureVisible(tester.element(reveal), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(reveal);
    await tester.pumpAndSettle();
    expect(find.text('00001234'), findsOneWidget);
    await tester.pump(const Duration(seconds: 56));
    expect(find.text('00001234'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('photos stay inside themed evidence screen and expire', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.dark,
        home: AdminEvidenceScreen(repository: FakeAdminReview(), path: 'mock', title: '면허 증빙'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.pump(const Duration(seconds: 56));
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(find.text('열람 시간이 지났어요. 다시 확인해 주세요.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('administrator views fit narrow width and doubled text in both themes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final theme in [YakriTheme.light, YakriTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: AdminReviewListScreen(repository: FakeAdminReview()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: AdminReviewDetailScreen(
              repository: FakeAdminReview(),
              application: application(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
