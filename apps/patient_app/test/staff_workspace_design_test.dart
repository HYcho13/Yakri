import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';

import 'staff_account_test.dart' show FakeStaff;

class EmptyStaff extends FakeStaff {
  EmptyStaff() {
    approved = true;
  }
  @override
  Future<List<StaffPharmacy>> pharmacies() async => [];
}

void main() {
  testWidgets('empty pharmacy inbox has structured status and menu instead of footer actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: StaffWorkspaceScreen(
          repository: EmptyStaff(),
          onSignOut: () async {},
          onPatientMode: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('응답 필요'), findsNWidgets(2));
    expect(find.text('0건'), findsNWidgets(2));
    expect(find.text('로그아웃'), findsNothing);
    final empty = find.text('아직 도착한 문의가 없어요');
    await tester.scrollUntilVisible(empty, 180, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(empty, findsOneWidget);
    expect(find.byTooltip('업무 메뉴'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('pharmacy cards fit 320px and doubled text in light and dark themes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final theme in [YakriTheme.light, YakriTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: StaffWorkspaceScreen(
              repository: EmptyStaff(),
              onSignOut: () async {},
              onPatientMode: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      final repo = FakeStaff()..approved = true;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: StaffWorkspaceScreen(
              repository: repo,
              onSignOut: () async {},
              onPatientMode: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('staff-send-inquiry-0001')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
