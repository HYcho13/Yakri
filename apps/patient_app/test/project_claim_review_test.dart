import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/admin_review_repository.dart';
import 'package:yakri_patient/domain/models/project_pharmacy_claim.dart';
import 'package:yakri_patient/ui/features/admin/widgets/project_claim_review_section.dart';

class FakeClaims implements ProjectClaimReviewRepository, ProjectClaimDecisionRepository {
  bool fail = false, approved = false;
  int approvals = 0;
  bool complete = true;
  String status = 'pending';
  String? rejection;
  @override
  Future<void> rejectProjectClaim(String id, {required int version, required String note}) async {
    expect(id, 'web-claim');
    rejection = note;
    status = 'rejected';
  }

  @override
  Future<List<ProjectPharmacyClaim>> projectClaims() async {
    if (fail) {
      throw Exception();
    }
    return [
      ProjectPharmacyClaim(
        id: 'web-claim',
        name: '웹 신청 약국',
        address: '모의 주소',
        approved: approved,
        proofComplete: complete,
        status: status,
        reviewNote: rejection,
      ),
    ];
  }

  @override
  Future<void> approveProjectClaim(String id, {required bool confirmed, int version = 0}) async {
    expect(id, 'web-claim');
    expect(confirmed, true);
    approvals++;
    approved = true;
  }
}

void main() {
  testWidgets('incomplete claim can be rejected with a reason but never approved', (tester) async {
    final repo = FakeClaims()..complete = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdaptiveBody(
            child: ListView(children: [ProjectClaimReviewSection(repository: repo)]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final reject = find.byKey(const ValueKey('project-reject-web-claim'));
    await tester.ensureVisible(reject);
    await tester.pumpAndSettle();
    await tester.tap(reject);
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, '미승인 확정')).onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextField), '면허 및 소속 증빙을 첨부해 주세요.');
    await tester.pumpAndSettle();
    await tester.tap(find.text('미승인 확정'));
    await tester.pumpAndSettle();
    expect(repo.rejection, '면허 및 소속 증빙을 첨부해 주세요.');
    expect(repo.approvals, 0);
    expect(find.text('검토 완료 · 미승인 — 수정·재제출 대기'), findsOneWidget);
    expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).onChanged, isNull);
  });
  testWidgets('web claim is visible but never approved until checked and tapped', (tester) async {
    final repo = FakeClaims();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdaptiveBody(
            child: ListView(children: [ProjectClaimReviewSection(repository: repo)]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('웹 신청 약국'), findsOneWidget);
    expect(repo.approvals, 0);
    final action = find.byKey(const ValueKey('project-approve-web-claim'));
    expect(tester.widget<FilledButton>(action).onPressed, isNotNull);
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(repo.approvals, 1);
    expect(find.text('프로젝트 승인 완료'), findsOneWidget);
  });
  testWidgets('lookup failure offers retry instead of empty approval list', (tester) async {
    final repo = FakeClaims()..fail = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdaptiveBody(
            child: ListView(children: [ProjectClaimReviewSection(repository: repo)]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('계정 연결 신청이 없어요.'), findsNothing);
    repo.fail = false;
    await tester.tap(find.text('계정 연결 신청 새로고침'));
    await tester.pumpAndSettle();
    expect(find.text('웹 신청 약국'), findsOneWidget);
  });
  for (final dark in [false, true]) {
    testWidgets('review workspace fits narrow width and doubled text ($dark)', (tester) async {
      tester.view.physicalSize = const Size(320, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? YakriTheme.dark : YakriTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(child: ProjectClaimReviewSection(repository: FakeClaims())),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('project-approve-web-claim')))
            .onPressed,
        isNotNull,
      );
    });
  }
  testWidgets('incomplete identity/evidence cannot be approved', (tester) async {
    final repo = FakeClaims()..complete = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdaptiveBody(
            child: ListView(children: [ProjectClaimReviewSection(repository: repo)]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('자료 보완 필요'), findsOneWidget);
    final action = find.byKey(const ValueKey('project-approve-web-claim'));
    expect(tester.widget<FilledButton>(action).onPressed, isNotNull);
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('웹 신청 약국 가입 검토'), findsOneWidget);
    expect(find.text('미승인 처리'), findsOneWidget);
    await tester.tap(find.text('미승인 처리'));
    await tester.pumpAndSettle();
    expect(find.text('미승인 사유'), findsOneWidget);
    expect(repo.approvals, 0);
  });
}
