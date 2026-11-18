import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';

import 'staff_account_test.dart' show FakeStaff;

class ArrivalStaff extends FakeStaff {
  ArrivalStaff() {
    approved = true;
  }
  final rows = <StaffInquiry>[];
  @override
  Future<List<StaffInquiry>> inquiries(String pharmacyId) async => List.of(rows);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('announces a newly arrived inquiry only on screen and respects sound toggle', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final repo = ArrivalStaff();
    final now = DateTime.now();
    StaffInquiry row(String id, DateTime created) => StaffInquiry(
      record: DemoInquiry(
        id: id,
        pharmacyName: 'QA',
        status: 'queued',
        createdAt: created,
        expiresAt: now.add(const Duration(hours: 1)),
      ),
      medicineNames: const ['QA'],
    );
    repo.rows.add(row('baseline', now));
    await tester.pumpWidget(
      MaterialApp(
        home: StaffWorkspaceScreen(repository: repo, onSignOut: () async {}, onPatientMode: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('staff-foreground-arrival')), findsNothing);
    expect(find.textContaining('기기 알림은 제공하지 않습니다'), findsOneWidget);
    final sound = find.byKey(const Key('staff-foreground-sound'));
    await tester.ensureVisible(sound);
    await tester.tap(sound);
    await tester.pump();
    repo.rows.add(row('new', now.add(const Duration(seconds: 1))));
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(find.text('새 문의 1건이 도착했어요'), findsOneWidget);
    expect(
      calls
          .where((c) => c.method == 'SystemSound.play' && c.arguments == 'SystemSoundType.alert')
          .length,
      1,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(
      calls
          .where((c) => c.method == 'SystemSound.play' && c.arguments == 'SystemSoundType.alert')
          .length,
      1,
    );
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('다른 화면'))),
          ),
    );
    await tester.pumpAndSettle();
    repo.rows.add(row('while-covered', now.add(const Duration(seconds: 2))));
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(
      calls
          .where((c) => c.method == 'SystemSound.play' && c.arguments == 'SystemSoundType.alert')
          .length,
      1,
    );
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(
      calls
          .where((c) => c.method == 'SystemSound.play' && c.arguments == 'SystemSoundType.alert')
          .length,
      2,
    );
    await tester.pumpWidget(const SizedBox());
  });
}
