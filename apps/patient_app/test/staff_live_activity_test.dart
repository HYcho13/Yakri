import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/services/staff_live_activity/staff_live_activity_owner_guard.dart';
import 'package:yakri_patient/data/services/staff_live_activity/staff_live_activity_service.dart';
import 'package:yakri_patient/ui/features/pharmacy/widgets/staff_live_activity_controls.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';

import 'staff_tablet_ux_test.dart' show TwoMedicineStaff;

class RecordingLiveActivity extends StaffLiveActivityService {
  @override
  bool get canUsePlatform => true;
  bool active = false, supported = true, stopResult = true;
  int starts = 0, stops = 0, invalidations = 0;
  final confirmedCalls = <(DateTime, int)>[];
  @override
  Future<StaffLiveActivityStatus> status() async =>
      StaffLiveActivityStatus(supported: supported, active: active);
  @override
  Future<bool> start() async {
    starts++;
    active = true;
    return true;
  }

  @override
  Future<bool> stop() async {
    stops++;
    if (stopResult) active = false;
    return stopResult;
  }

  @override
  Future<void> invalidate() async {
    invalidations++;
  }

  @override
  Future<void> confirmed(DateTime timestamp, int recentUnreceivedCount) async {
    confirmedCalls.add((timestamp, recentUnreceivedCount));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('explicit start uses confirmed time and count, background invalidates, stop works', (
    tester,
  ) async {
    final live = RecordingLiveActivity();
    final when = DateTime.utc(2026, 11, 17, 12);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StaffLiveActivityControls(
            service: live,
            lastConfirmedAt: when,
            recentUnreceivedCount: 2,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('즉시 알림이나 갱신을 보장하지 않아요'), findsOneWidget);
    expect(live.starts, 0);
    await tester.tap(find.byKey(const Key('staff-live-activity-toggle')));
    await tester.pumpAndSettle();
    expect(live.starts, 1);
    expect(live.confirmedCalls, [(when, 2)]);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(live.invalidations, greaterThanOrEqualTo(1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.tap(find.byKey(const Key('staff-live-activity-toggle')));
    await tester.pumpAndSettle();
    expect(live.stops, 1);
    expect(find.text('잠금 화면 현황 켜기'), findsOneWidget);
  });
  testWidgets('failed stop remains active and explains failure', (tester) async {
    final live = RecordingLiveActivity()
      ..active = true
      ..stopResult = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StaffLiveActivityControls(
            service: live,
            lastConfirmedAt: null,
            recentUnreceivedCount: 0,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('staff-live-activity-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('잠금 화면 현황 끄기'), findsOneWidget);
    expect(find.textContaining('끄지 못했어요'), findsOneWidget);
  });
  testWidgets('revoked staff access stops activity', (tester) async {
    final repo = TwoMedicineStaff();
    final live = RecordingLiveActivity()..active = true;
    await tester.pumpWidget(
      MaterialApp(
        home: StaffWorkspaceScreen(
          repository: repo,
          onSignOut: () async {},
          onPatientMode: () {},
          liveActivityService: live,
        ),
      ),
    );
    await tester.pumpAndSettle();
    repo.approved = false;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(live.stops, greaterThanOrEqualTo(1));
  });
  test('owner change ends live activity; unchanged owner does not', () async {
    final live = RecordingLiveActivity()..active = true;
    final guard = StaffLiveActivityOwnerGuard(live, initialOwner: 'account-a');
    guard.onAuthChanged('account-a');
    expect(live.stops, 0);
    guard.onAuthChanged('account-b');
    await Future<void>.delayed(Duration.zero);
    expect(live.stops, 1);
    guard.onAuthChanged(null);
    await Future<void>.delayed(Duration.zero);
    expect(live.stops, 2);
  });
  test('background callback dispatches and converts failures to false', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('test/live-activity-background');
    const codec = StandardMethodCodec();
    final service = StaffLiveActivityService(channel: channel);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Future<Object?> invoke() async {
      final result = await messenger.handlePlatformMessage(
        channel.name,
        codec.encodeMethodCall(const MethodCall('backgroundRefresh')),
        null,
      );
      return result == null ? null : codec.decodeEnvelope(result);
    }

    service.setBackgroundRefreshHandler(() async => true);
    expect(await invoke(), true);
    service.setBackgroundRefreshHandler(() async => throw StateError('failed'));
    expect(await invoke(), false);
    service.setBackgroundRefreshHandler(null);
    expect(await invoke(), isNull);
  });
  test('background confirmation uses its own native authorization path', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('test/live-activity-background-confirmation');
    final methods = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        methods.add(call.method);
        return true;
      },
    );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    final service = StaffLiveActivityService(channel: channel);
    expect(await service.confirmBackground(DateTime.utc(2026), 1), isTrue);
    expect(methods, ['backgroundConfirmed']);
  });
  test('missing native plugin never blocks logout cleanup', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('test/live-activity-missing');
    final service = StaffLiveActivityService(channel: channel);
    expect(await service.stop(), false);
    await service.invalidate();
  });
}
