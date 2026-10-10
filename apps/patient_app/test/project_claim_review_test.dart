import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/admin_review_repository.dart';
import 'package:yakri_patient/domain/models/project_pharmacy_claim.dart';
import 'package:yakri_patient/ui/features/admin/widgets/project_claim_review_section.dart';

class FakeClaims implements ProjectClaimReviewRepository {
  bool fail = false, approved = false;
  int approvals = 0;
  bool complete = true;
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
  testWidgets('web claim is visible but never approved until checked and tapped', (tester) async {
    final repo = FakeClaims();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: ProjectClaimReviewSection(repository: repo)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('웹 신청 약국'), findsOneWidget);
    expect(repo.approvals, 0);
    final action = find.byKey(const ValueKey('project-approve-web-claim'));
    expect(tester.widget<FilledButton>(action).onPressed, isNull);
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.ensureVisible(action);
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
          body: SingleChildScrollView(child: ProjectClaimReviewSection(repository: repo)),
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
        isNull,
      );
    });
  }
  testWidgets('incomplete identity/evidence cannot be approved', (tester) async {
    final repo = FakeClaims()..complete = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: ProjectClaimReviewSection(repository: repo)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('자료 보완 필요'), findsOneWidget);
    final action = find.byKey(const ValueKey('project-approve-web-claim'));
    expect(tester.widget<FilledButton>(action).onPressed, isNull);
    expect(repo.approvals, 0);
  });
}
