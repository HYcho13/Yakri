import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/operations_repository.dart';
import 'package:yakri_patient/domain/models/admin_operations.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_home_screen.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_operations_screen.dart';
import 'package:yakri_patient/ui/features/support/views/support_screen.dart';

import 'support/fakes.dart';

class FakeOperations implements OperationsRepository {
  int creations = 0, saves = 0;
  bool? intake, response;
  String? reason;
  final pharmacy = const OperationItem(
    id: 'pharmacy',
    title: '검증용 약국',
    subtitle: '테스트 주소',
    status: '접수 가능',
    data: {'id': 'pharmacy', 'version': 0, 'pause_intake': false, 'pause_response': false},
  );
  @override
  Future<AdminDashboard> dashboard() async => const AdminDashboard(2, 3, 1, 4);
  @override
  Future<List<OperationItem>> list(AdminModule kind, {String search = ''}) async =>
      kind == AdminModule.pharmacies ? [pharmacy] : [];
  @override
  Future<Map<String, dynamic>> detail(AdminModule kind, String id) async => {
    'id': id,
    'body': '검증 고객 문의',
    'status': 'open',
    'version': 0,
  };
  @override
  Future<void> cancelInquiry(String id, String reason) async {
    saves++;
  }

  @override
  Future<void> setPharmacy(
    OperationItem item,
    bool pauseIntake,
    bool pauseResponse,
    String why,
  ) async {
    saves++;
    intake = pauseIntake;
    response = pauseResponse;
    reason = why;
  }

  @override
  Future<void> replySupport(OperationItem item, String reply, String status) async {
    saves++;
  }

  @override
  Future<List<OperationItem>> ownSupport() async => [];
  @override
  Future<void> createSupport(String category, String subject, String body, bool consent) async {
    creations++;
  }
}

Future<void> reach(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(f, 180, scrollable: find.byType(Scrollable).first);
  await Scrollable.ensureVisible(tester.element(f), alignment: 0.5);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('dashboard shows server counts and native management modules', (tester) async {
    final repo = FakeOperations();
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.dark,
        home: AdminHomeScreen(
          email: 'admin@example.test',
          authRepository: FakeAuthRepository(signedIn: true),
          agreementRepository: FakeAgreementRepository(),
          operationsRepository: repo,
          onOpenReview: () async {},
          onAccount: () async {},
          onSignOut: () async {},
          onPatientMode: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('운영자 / 관리자'), findsOneWidget);
    expect(find.text('2건'), findsOneWidget);
    expect(find.text('3건'), findsOneWidget);
    expect(find.text('4건'), findsOneWidget);
    await reach(tester, find.text('약국 관리'));
    await tester.tap(find.text('약국 관리'));
    await tester.pumpAndSettle();
    expect(find.text('검증용 약국'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('pharmacy suspension requires a reason and explicit save confirmation', (
    tester,
  ) async {
    final repo = FakeOperations();
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: AdminOperationDetailScreen(
          repository: repo,
          kind: AdminModule.pharmacies,
          item: repo.pharmacy,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await reach(tester, find.text('신규 문의 접수 중지'));
    await tester.tap(find.text('신규 문의 접수 중지'));
    await tester.pump();
    await reach(tester, find.byKey(const Key('operation-note')));
    await tester.enterText(find.byKey(const Key('operation-note')), '문제 확인 중 접수를 잠시 중지');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await reach(tester, find.byKey(const Key('operation-save')));
    await tester.tap(find.byKey(const Key('operation-save')));
    await tester.pumpAndSettle();
    expect(repo.saves, 0);
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(repo.saves, 1);
    expect(repo.intake, true);
    expect(repo.response, false);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('customer support needs content and separate collection consent', (tester) async {
    final repo = FakeOperations();
    await tester.pumpWidget(MaterialApp(home: SupportComposeScreen(repository: repo)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('support-subject')), '앱 오류 문의');
    await reach(tester, find.byKey(const Key('support-body')));
    await tester.enterText(find.byKey(const Key('support-body')), '약국 문의 화면을 여는 중 오류가 생겼어요.');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await reach(tester, find.byKey(const Key('support-submit')));
    await tester.tap(find.byKey(const Key('support-submit')));
    await tester.pumpAndSettle();
    expect(repo.creations, 0);
    await reach(tester, find.byKey(const Key('support-consent')));
    await tester.tap(find.byKey(const Key('support-consent')));
    await tester.pump();
    await reach(tester, find.byKey(const Key('support-submit')));
    await tester.tap(find.byKey(const Key('support-submit')));
    await tester.pumpAndSettle();
    expect(repo.creations, 1);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('operations dashboard fits 320px doubled text in both themes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final theme in [YakriTheme.light, YakriTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: AdminHomeScreen(
              email: 'admin@example.test',
              authRepository: FakeAuthRepository(signedIn: true),
              agreementRepository: FakeAgreementRepository(),
              operationsRepository: FakeOperations(),
              onOpenReview: () async {},
              onAccount: () async {},
              onSignOut: () async {},
              onPatientMode: () {},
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
