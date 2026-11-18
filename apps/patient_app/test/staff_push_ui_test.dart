import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/data/services/staff_push/staff_push_manager.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';

import 'staff_account_test.dart' show FakeStaff;
import 'staff_push_manager_test.dart' show FakeGateway, FakeTokens;

class PushStaff extends FakeStaff implements StaffPushProvider {
  PushStaff(this.manager) {
    approved = true;
  }
  final StaffPushManager manager;
  @override
  StaffPushManager createStaffPushManager() => manager;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  testWidgets('configured opt-in requires consent before registration and can be disabled', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final source = FakeTokens(), gateway = FakeGateway();
    final manager = StaffPushManager(source: source, gateway: gateway);
    final repo = PushStaff(manager);
    await tester.pumpWidget(
      MaterialApp(
        home: StaffWorkspaceScreen(repository: repo, onSignOut: () async {}, onPatientMode: () {}),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('staff-push-toggle'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(button.hitTestable(), findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
      find.text(
        '이 기기의 알림 식별자를 Firebase와 YakRi 서버에 등록합니다. 알림에는 약품명이나 개인정보를 표시하지 않습니다. 기기와 서버 설정이 준비된 경우에만 전달됩니다.',
      ),
      findsOneWidget,
    );
    expect(source.requests, 0);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(source.requests, 0);
    expect(gateway.registered, isEmpty);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('동의하고 계속'));
    await tester.pumpAndSettle();
    expect(source.requests, 1);
    expect(gateway.registered, hasLength(1));
    expect(find.textContaining('알림 전달은 서버 연결 상태를 별도로 확인'), findsOneWidget);
    expect(find.text('기기 알림 끄기'), findsOneWidget);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
    expect(button.hitTestable(), findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
    expect(gateway.unregistered, 1);
    await tester.pumpWidget(const SizedBox());
    manager.dispose();
    await source.controller.close();
    await gateway.auth.close();
  });
  testWidgets('uncertain registration offers a visible retryable off state', (tester) async {
    tester.view.physicalSize = const Size(1180, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final source = FakeTokens()..failDelete = true,
        gateway = FakeGateway()
          ..failRegisterAfterCommit = true
          ..failUnregister = true;
    final manager = StaffPushManager(source: source, gateway: gateway);
    await tester.pumpWidget(
      MaterialApp(
        home: StaffWorkspaceScreen(
          repository: PushStaff(manager),
          onSignOut: () async {},
          onPatientMode: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('staff-push-toggle'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('동의하고 계속'));
    await tester.pumpAndSettle();
    expect(manager.enabled, isTrue);
    expect(manager.confirmed, isFalse);
    expect(find.byKey(const Key('staff-push-error')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('staff-push-error'))).data,
      contains('등록 상태를 확인하지 못했어요'),
    );
    expect(find.text('기기 알림 끄기'), findsOneWidget);
    gateway.failUnregister = false;
    source.failDelete = false;
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
    expect(manager.enabled, isFalse);
    await tester.pumpWidget(const SizedBox());
    manager.dispose();
    await source.controller.close();
    await gateway.auth.close();
  });

  testWidgets('leaving workspace retains logout observer and revokes prior opt-in', (tester) async {
    final source = FakeTokens(), gateway = FakeGateway();
    final manager = StaffPushManager(source: source, gateway: gateway);
    await tester.runAsync(() => manager.enable('clinic'));
    await tester.pumpWidget(
      MaterialApp(
        home: StaffWorkspaceScreen(
          repository: PushStaff(manager),
          onSignOut: () async {},
          onPatientMode: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    gateway.ownerId = null;
    gateway.auth.add(null);
    for (var attempt = 0; attempt < 50 && source.deleted == 0; attempt++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(source.deleted, 1);
    expect(manager.enabled, isFalse);
    expect(await const FlutterSecureStorage().read(key: 'yakri-staff-push:owner-a'), isNull);
    manager.dispose();
    await source.controller.close();
    await gateway.auth.close();
  });

  testWidgets('unconfigured provider cannot request notification permission', (tester) async {
    final source = FakeTokens()..configured = false, gateway = FakeGateway();
    final manager = StaffPushManager(source: source, gateway: gateway);
    await tester.pumpWidget(
      MaterialApp(
        home: StaffWorkspaceScreen(
          repository: PushStaff(manager),
          onSignOut: () async {},
          onPatientMode: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('staff-push-toggle'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
    expect(source.requests, 0);
    await tester.pumpWidget(const SizedBox());
    manager.dispose();
    await source.controller.close();
    await gateway.auth.close();
  });
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('push consent dialog fits 320px at double text in $brightness', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final source = FakeTokens(), gateway = FakeGateway();
      final manager = StaffPushManager(source: source, gateway: gateway);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: StaffWorkspaceScreen(
            repository: PushStaff(manager),
            onSignOut: () async {},
            onPatientMode: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.byKey(const Key('staff-push-toggle'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('취소').hitTestable(), findsOneWidget);
      expect(find.text('동의하고 계속').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(source.requests, 0);
      await tester.pumpWidget(const SizedBox());
      manager.dispose();
      await source.controller.close();
      await gateway.auth.close();
    });
  }
  testWidgets('OS denial offers settings without requesting permission again', (tester) async {
    final source = FakeTokens()..allowed = false;
    final gateway = FakeGateway();
    final manager = StaffPushManager(source: source, gateway: gateway);
    var settingsOpened = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StaffWorkspaceScreen(
          repository: PushStaff(manager),
          onSignOut: () async {},
          onPatientMode: () {},
          openNotificationSettings: () async {
            settingsOpened++;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byKey(const Key('staff-push-toggle'));
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('동의하고 계속'));
    await tester.pumpAndSettle();
    expect(find.text('기기 설정에서 약리의 알림을 허용해 주세요.'), findsOneWidget);
    final settings = find.byKey(const Key('staff-push-open-settings'));
    await tester.ensureVisible(settings);
    await tester.pumpAndSettle();
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(settingsOpened, 1);
    expect(source.requests, 1);
    expect(gateway.registered, isEmpty);
    await tester.pumpWidget(const SizedBox());
    manager.dispose();
    await source.controller.close();
    await gateway.auth.close();
  });
}
