import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/services/staff_push/staff_push_manager.dart';
import 'package:yakri_patient/data/services/staff_push/firebase_staff_push_source.dart';

class FakeTokens implements StaffPushTokenSource {
  @override
  bool configured = true;
  bool allowed = true;
  bool failDelete = false;
  int requests = 0, deleted = 0, permissionChecks = 0, tokenReads = 0;
  String? value = 'fcm-fake-token';
  final controller = StreamController<String>.broadcast();
  @override
  Future<bool> requestPermission() async {
    requests++;
    return allowed;
  }

  @override
  Future<bool> hasPermission() async {
    permissionChecks++;
    return allowed;
  }

  @override
  Future<String?> token() async {
    tokenReads++;
    return value;
  }

  @override
  Stream<String> get refreshedTokens => controller.stream;
  @override
  Future<void> deleteToken() async {
    deleted++;
    if (failDelete) throw StateError('offline');
  }
}

class FakeGateway implements StaffPushGateway {
  @override
  String? ownerId = 'owner-a';
  final auth = StreamController<String?>.broadcast();
  @override
  Stream<String?> get ownerChanges => auth.stream;
  bool allowed = true;
  bool failUnregister = false;
  bool failRegisterAfterCommit = false;
  int accessChecks = 0, unregistered = 0;
  final registered = <({String pharmacy, String installation, String token})>[];
  Completer<void>? pause;
  @override
  Future<bool> hasPharmacyAccess(String pharmacyId) async {
    accessChecks++;
    return allowed;
  }

  @override
  Future<void> register(
    String ownerId,
    String pharmacyId,
    String installationId,
    String token,
  ) async {
    if (pause != null) await pause!.future;
    registered.add((pharmacy: pharmacyId, installation: installationId, token: token));
    if (failRegisterAfterCommit) throw StateError('response lost');
  }

  @override
  Future<void> unregister(String ownerId, String installationId) async {
    unregistered++;
    if (failUnregister) throw StateError('offline');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeTokens tokens;
  late FakeGateway gateway;
  late StaffPushManager manager;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    tokens = FakeTokens();
    gateway = FakeGateway();
    manager = StaffPushManager(source: tokens, gateway: gateway);
  });
  tearDown(() async {
    manager.dispose();
    await tokens.controller.close();
    await gateway.auth.close();
  });
  test('real Firebase source stays disabled without explicit build configuration', () async {
    const source = FirebaseStaffPushSource();
    expect(source.configured, isFalse);
    await expectLater(source.requestPermission(), throwsStateError);
  });

  test('unconfigured and unassigned staff cannot request OS permission', () async {
    tokens.configured = false;
    await expectLater(manager.enable('a'), throwsStateError);
    expect(tokens.requests, 0);
    expect(gateway.accessChecks, 0);
    tokens.configured = true;
    gateway.allowed = false;
    await expectLater(manager.enable('a'), throwsStateError);
    expect(tokens.requests, 0);
    expect(gateway.registered, isEmpty);
  });
  test('no prior opt-in causes no permissions, token, or network calls on startup', () async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(gateway.accessChecks, 0);
    expect(gateway.registered, isEmpty);
    expect(tokens.requests, 0);
    expect(tokens.permissionChecks, 0);
    expect(tokens.tokenReads, 0);
  });
  test('previously opted-in user is restored after authenticated app restart', () async {
    await manager.enable('a');
    manager.dispose();
    manager = StaffPushManager(source: tokens, gateway: gateway);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(manager.enabledPharmacy, 'a');
    expect(manager.confirmed, isTrue);
    expect(gateway.registered, hasLength(2));
    expect(tokens.requests, 1);
  });
  test('concurrent workspace and startup restore share a single registration', () async {
    await manager.enable('a');
    manager.dispose();
    manager = StaffPushManager(source: tokens, gateway: gateway);
    final results = await Future.wait([manager.restore(), manager.restore()]);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(results, [true, true]);
    expect(gateway.registered, hasLength(2));
    expect(gateway.unregistered, 0);
    expect(tokens.requests, 1);
  });
  test('revoked staff on restart is cleaned without a new permission prompt', () async {
    await manager.enable('a');
    manager.dispose();
    gateway.allowed = false;
    manager = StaffPushManager(source: tokens, gateway: gateway);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(manager.enabled, isFalse);
    expect(gateway.registered, hasLength(1));
    expect(gateway.unregistered, 1);
    expect(tokens.requests, 1);
    expect(tokens.deleted, 1);
  });
  test('account switch cleans old opt-in before restoring the new owner', () async {
    await manager.enable('a');
    await const FlutterSecureStorage().write(
      key: 'yakri-staff-push:owner-b',
      value: '{"pharmacy":"b","state":"confirmed"}',
    );
    gateway.ownerId = 'owner-b';
    gateway.auth.add('owner-b');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(tokens.deleted, 1);
    expect(manager.enabledPharmacy, 'b');
    expect(gateway.registered, hasLength(2));
    expect(tokens.requests, 1);
    expect(await const FlutterSecureStorage().read(key: 'yakri-staff-push:owner-a'), isNull);
  });

  test('explicit consent registers scoped device and handles a token refresh', () async {
    await manager.enable('a');
    expect(tokens.requests, 1);
    expect(manager.enabledPharmacy, 'a');
    expect(gateway.registered.single.token, 'fcm-fake-token');
    final raw = await const FlutterSecureStorage().read(key: 'yakri-staff-push:owner-a');
    expect(raw, isNot(contains('fcm-fake-token')));
    tokens.controller.add('refreshed-token');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(gateway.registered.last.token, 'refreshed-token');
    await manager.disable();
    expect(gateway.unregistered, 1);
    expect(tokens.deleted, 1);
    expect(manager.enabled, isFalse);
  });
  test('restore uses previous consent without another permission prompt', () async {
    await manager.enable('a');
    manager.dispose();
    manager = StaffPushManager(source: tokens, gateway: gateway);
    expect(await manager.restore(), isTrue);
    expect(tokens.requests, 1);
    expect(gateway.registered, hasLength(2));
  });
  test('a denied OS prompt cannot register', () async {
    tokens.allowed = false;
    await expectLater(manager.enable('a'), throwsStateError);
    expect(gateway.registered, isEmpty);
    expect(await const FlutterSecureStorage().read(key: 'yakri-staff-push:owner-a'), isNull);
  });
  test('sign-out disables the local FCM registration and clears opt-in', () async {
    await manager.enable('a');
    gateway.ownerId = null;
    gateway.auth.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(tokens.deleted, 1);
    expect(manager.enabled, isFalse);
    expect(await const FlutterSecureStorage().read(key: 'yakri-staff-push:owner-a'), isNull);
  });

  test('account deletion clears local registration without a server RPC', () async {
    await manager.enable('a');
    gateway.ownerId = null;
    await manager.clearAfterAccountDeletion('owner-a');
    expect(tokens.deleted, 1);
    expect(gateway.unregistered, 0);
    expect(manager.enabled, isFalse);
    expect(await const FlutterSecureStorage().read(key: 'yakri-staff-push:owner-a'), isNull);
  });

  test('scope revocation on refresh removes registration', () async {
    await manager.enable('a');
    gateway.allowed = false;
    tokens.controller.add('refreshed-token');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(gateway.registered, hasLength(1));
    expect(gateway.unregistered, 1);
    expect(manager.enabled, isFalse);
  });
  test('failed disable preserves explicit consent state for a retry', () async {
    await manager.enable('a');
    gateway.failUnregister = true;
    await expectLater(manager.disable(), throwsStateError);
    expect(manager.enabled, isTrue);
    expect(await const FlutterSecureStorage().read(key: 'yakri-staff-push:owner-a'), isNotNull);
    gateway.failUnregister = false;
    await manager.disable();
    expect(manager.enabled, isFalse);
  });
  test('revoked permission with failed cleanup remains off after it later returns', () async {
    await manager.enable('a');
    gateway.allowed = false;
    gateway.failUnregister = true;
    tokens.failDelete = true;
    tokens.controller.add('rotated-fid');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(manager.disabling, isTrue);
    expect(await const FlutterSecureStorage().read(key: 'yakri-staff-push-off:owner-a'), 'off');
    manager.dispose();
    gateway.allowed = true;
    manager = StaffPushManager(source: tokens, gateway: gateway);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(gateway.registered, hasLength(1));
    expect(manager.disabling, isTrue);
    gateway.failUnregister = false;
    tokens.failDelete = false;
    await manager.disable();
  });

  test('failed opt-out remains off across restart and never auto-registers', () async {
    await manager.enable('a');
    gateway.failUnregister = true;
    tokens.failDelete = true;
    await expectLater(manager.disable(), throwsStateError);
    expect(manager.disabling, isTrue);
    expect(await const FlutterSecureStorage().read(key: 'yakri-staff-push-off:owner-a'), 'off');
    manager.dispose();
    manager = StaffPushManager(source: tokens, gateway: gateway);
    await Future<void>.delayed(const Duration(milliseconds: 35));
    expect(gateway.registered, hasLength(1));
    expect(tokens.tokenReads, 1);
    expect(manager.disabling, isTrue);
    gateway.failUnregister = false;
    tokens.failDelete = false;
    await manager.disable();
    expect(manager.enabled, isFalse);
    expect(await const FlutterSecureStorage().read(key: 'yakri-staff-push-off:owner-a'), isNull);
    expect(
      await const FlutterSecureStorage().read(key: 'yakri-staff-push-pending-revocation'),
      isNull,
    );
  });

  test('account switch cannot restore another owner while old FID revocation fails', () async {
    await manager.enable('a');
    await const FlutterSecureStorage().write(
      key: 'yakri-staff-push:owner-b',
      value: '{"pharmacy":"b","state":"confirmed"}',
    );
    tokens.failDelete = true;
    gateway.ownerId = 'owner-b';
    gateway.auth.add('owner-b');
    await Future<void>.delayed(const Duration(milliseconds: 35));
    expect(manager.disabling, isTrue);
    expect(gateway.registered, hasLength(1));
    expect(tokens.tokenReads, 1);
    manager.dispose();
    manager = StaffPushManager(source: tokens, gateway: gateway);
    await Future<void>.delayed(const Duration(milliseconds: 35));
    expect(gateway.registered, hasLength(1));
    expect(tokens.tokenReads, 1);
    tokens.failDelete = false;
    expect(await manager.restore(), isTrue);
    expect(manager.enabledPharmacy, 'b');
    expect(gateway.registered, hasLength(2));
    expect(await const FlutterSecureStorage().read(key: 'yakri-staff-push:owner-a'), isNull);
  });

  test('ambiguous registration stays pending when cleanup also fails', () async {
    gateway.failRegisterAfterCommit = true;
    gateway.failUnregister = true;
    tokens.failDelete = true;
    await expectLater(manager.enable('a'), throwsStateError);
    expect(gateway.registered, hasLength(1));
    expect(manager.enabled, isTrue);
    expect(manager.confirmed, isFalse);
    final saved = await const FlutterSecureStorage().read(key: 'yakri-staff-push:owner-a');
    expect(saved, contains('pending'));
    expect(saved, isNot(contains('fcm-fake-token')));
    gateway.failUnregister = false;
    tokens.failDelete = false;
    await manager.disable();
    expect(manager.enabled, isFalse);
    expect(await const FlutterSecureStorage().read(key: 'yakri-staff-push:owner-a'), isNull);
  });

  test('refresh with lost response remains pending instead of claiming success', () async {
    await manager.enable('a');
    expect(manager.confirmed, isTrue);
    gateway.failRegisterAfterCommit = true;
    tokens.controller.add('rotated-fid');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(manager.enabled, isTrue);
    expect(manager.confirmed, isFalse);
    expect(
      await const FlutterSecureStorage().read(key: 'yakri-staff-push:owner-a'),
      contains('pending'),
    );
  });

  test('disable racing registration revokes the late result', () async {
    gateway.pause = Completer<void>();
    final enabling = manager.enable('a');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final disabling = manager.disable();
    gateway.pause!.complete();
    await expectLater(enabling, throwsStateError);
    await disabling;
    expect(manager.enabled, isFalse);
    expect(gateway.unregistered, greaterThanOrEqualTo(1));
    expect(await const FlutterSecureStorage().read(key: 'yakri-staff-push:owner-a'), isNull);
  });
}
