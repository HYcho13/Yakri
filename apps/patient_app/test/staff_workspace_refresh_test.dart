import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';

import 'staff_account_test.dart' show FakeStaff, staffReach;

class RefreshStaff extends FakeStaff {
  RefreshStaff() {
    approved = true;
  }
  bool offline = false;
  @override
  Future<StaffAccountContext> accountContext() async {
    if (offline) throw Exception('network unavailable');
    return super.accountContext();
  }

  @override
  Future<List<StaffPharmacy>> pharmacies() async => [
    const StaffPharmacy(id: 'clinic', name: '첫 약국', pendingCount: 1),
    const StaffPharmacy(id: 'other', name: '두번째 약국', pendingCount: 0),
  ];
  @override
  Future<List<StaffInquiry>> inquiries(String id) async => id == 'other' ? [] : super.inquiries(id);
}

Future<void> mount(WidgetTester tester, RefreshStaff repo) async {
  await tester.pumpWidget(
    MaterialApp(
      home: StaffWorkspaceScreen(repository: repo, onSignOut: () async {}, onPatientMode: () {}),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('polling does not disable drafts or pharmacy selection', (tester) async {
    final repo = RefreshStaff();
    await mount(tester, repo);
    repo.pendingInquiries = Completer();
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    final dropdown = tester.widget<DropdownButtonFormField<String>>(
      find.byType(DropdownButtonFormField<String>),
    );
    expect(dropdown.onChanged, isNotNull);
    final choice = find.byKey(const ValueKey('staff-response-inquiry-0001-0-available'));
    await staffReach(tester, choice);
    await tester.tap(choice);
    await tester.pump();
    expect(find.text('담당자 업무 권한이 필요해요'), findsNothing);
    repo.pendingInquiries!.complete([]);
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('transient network error retains approved workspace and draft', (tester) async {
    final repo = RefreshStaff();
    await mount(tester, repo);
    repo.offline = true;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('담당자 업무 권한이 필요해요'), findsNothing);
    final choice = find.byKey(const ValueKey('staff-response-inquiry-0001-0-available'));
    await staffReach(tester, choice);
    await tester.tap(choice);
    await tester.pump();
    expect(repo.sent, isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('switching pharmacy discards a late old fetch', (tester) async {
    final repo = RefreshStaff();
    await mount(tester, repo);
    repo.pendingInquiries = Completer();
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    tester
        .widget<DropdownButtonFormField<String>>(find.byType(DropdownButtonFormField<String>))
        .onChanged!('other');
    await tester.pumpAndSettle();
    repo.pendingInquiries!.complete(await FakeStaff().inquiries('clinic'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('staff-response-inquiry-0001-0-available')), findsNothing);
    expect(find.text('담당자 업무 권한이 필요해요'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('actual revocation still clears workspace', (tester) async {
    final repo = RefreshStaff();
    await mount(tester, repo);
    repo.approved = false;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('담당자 업무 권한이 필요해요'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
