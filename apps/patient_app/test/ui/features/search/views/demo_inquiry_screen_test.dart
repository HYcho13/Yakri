import 'package:yakri_patient/data/repositories/inquiry_stock_advisory_repository.dart';
import 'package:yakri_patient/l10n/app_localizations.dart';
import 'package:yakri_patient/data/services/patient_inquiry_live_activity.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:yakri_patient/ui/features/search/widgets/inquiry_receipt_hero.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/features/search/views/demo_inquiry_screen.dart';

class FakeDemo implements DemoInquiryRepository {
  String? target;
  int sends = 0;
  bool fail = false;
  DemoInquiry? nextResponse;
  Completer<DemoInquiry>? pending;
  DemoInquiry row(String status) =>
      DemoInquiry(id: 'demo-id', pharmacyName: '선택 약국', status: status, expiresAt: DateTime(2099));
  @override
  Future<DemoInquiry> sendDemo(InquiryDraft draft, String pharmacyId) async {
    sends++;
    target = pharmacyId;
    if (fail) throw const InquiryRepositoryException('다시 시도해 주세요');
    return pending != null ? pending!.future : row('queued');
  }

  @override
  Future<DemoInquiry> fetchDemo(String id) async => nextResponse ?? row('queued');
  @override
  Future<DemoInquiry> cancelDemo(String id) async => row('cancelled');
}

class FakeStockAdvisoryDemo extends FakeDemo implements InquiryStockAdvisoryRepository {
  int reads = 0;

  @override
  Future<InquiryStockAdvisory?> fetchStockAdvisory(String inquiryId) async {
    reads++;
    return InquiryStockAdvisory(
      hours: '09:00–18:00',
      hoursConfirmedAt: DateTime.now(),
      items: [
        AdvisoryStockItem('합성 품목', AdvisoryStockStatus.available, DateTime.now()),
        AdvisoryStockItem(
          '오래된 품목',
          AdvisoryStockStatus.available,
          DateTime.now().subtract(const Duration(hours: 7)),
        ),
      ],
    );
  }
}

Future<void> mount(
  WidgetTester tester,
  FakeDemo fake, {
  String? initialId,
  bool dark = false,
  double textScale = 1,
  Future<bool> Function(Uri)? openPhone,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? YakriTheme.dark : YakriTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: DemoInquiryScreen(
        repository: fake,
        openPhone: openPhone ?? (_) async => true,
        initialPharmacyId: initialId,
        draft: InquiryDraft(
          medicineItems: const [InquiryMedicineItem(displayName: '약품')],
          radiusMeters: 1000,
          location: const EphemeralLocation(latitude: 37, longitude: 127),
        ),
        pharmacies: const [
          InquiryPharmacy(id: 'a', displayName: '첫 약국', address: '주소', distanceMeters: 100),
          InquiryPharmacy(
            id: 'b',
            displayName: '선택 약국',
            address: '주소',
            distanceMeters: 200,
            phoneNumber: '02-1234-5678',
          ),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets('pending inquiry shows published facts with freshness and keeps waiting', (
    tester,
  ) async {
    final fake = FakeStockAdvisoryDemo();
    await tester.pumpWidget(
      MaterialApp(
        home: DemoInquiryScreen(
          repository: fake,
          initialRecord: fake.row('queued'),
          liveOwnerForTesting: () => 'test-patient',
          draft: InquiryDraft(
            medicineItems: const [InquiryMedicineItem(displayName: '합성 품목')],
            radiusMeters: 1000,
            location: const EphemeralLocation(latitude: 37, longitude: 127),
          ),
          pharmacies: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('약국 공개 정보'), 160);
    expect(find.text('일반 영업시간 · 09:00–18:00'), findsOneWidget);
    expect(find.text('CSV 기록상 보유'), findsOneWidget);
    expect(find.text('재고 확인 필요'), findsOneWidget);
    expect(fake.reads, 1);
    fake.nextResponse = fake.row('responded');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('약국 공개 정보'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Live Activity medicine visibility starts off and explains exposure', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const liveChannel = MethodChannel('kr.ac.daelim.yakri/staff_live_activity');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      liveChannel,
      (_) async => true,
    );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(liveChannel, null),
    );
    final fake = FakeDemo();
    await tester.pumpWidget(
      MaterialApp(
        home: DemoInquiryScreen(
          repository: fake,
          initialRecord: fake.row('queued'),
          draft: InquiryDraft(
            medicineItems: const [InquiryMedicineItem(displayName: '가상 약품')],
            radiusMeters: 1000,
            location: const EphemeralLocation(latitude: 37, longitude: 127),
          ),
          pharmacies: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final toggle = find.byKey(const Key('live-activity-medicine-toggle'));
    await tester.scrollUntilVisible(toggle, 150);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(find.textContaining('다른 사람이 볼 수 있어요'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
  });
  testWidgets('medicine display is explicit, removable and bound to the original account', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('test/live-medicine-choice');
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        calls.add(call);
        return true;
      },
    );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    var owner = 'owner-a';
    final fake = FakeDemo();
    await tester.pumpWidget(
      MaterialApp(
        home: DemoInquiryScreen(
          repository: fake,
          initialRecord: fake.row('queued'),
          liveActivityService: const PatientInquiryLiveActivity(channel: channel),
          liveOwnerForTesting: () => owner,
          draft: InquiryDraft(
            medicineItems: const [
              InquiryMedicineItem(displayName: '가상 약 A'),
              InquiryMedicineItem(displayName: '가상 약 B'),
            ],
            radiusMeters: 1000,
            location: const EphemeralLocation(latitude: 37, longitude: 127),
          ),
          pharmacies: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final toggle = find.byKey(const Key('live-activity-medicine-toggle'));
    await tester.scrollUntilVisible(toggle, 150);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    final shown = calls.lastWhere((call) => call.method == 'patientUpdate');
    expect((shown.arguments as Map)['medicineSummary'], '가상 약 A 외 1개');
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    final hidden = calls.lastWhere((call) => call.method == 'patientUpdate');
    expect((hidden.arguments as Map).containsKey('medicineSummary'), isFalse);
    final before = calls.where((call) => call.method == 'patientUpdate').length;
    owner = 'owner-b';
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(calls.where((call) => call.method == 'patientUpdate').length, before);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
  });
  testWidgets('medicine visibility choice explains exposure in English', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('test/english-live-privacy');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => true,
    );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    final fake = FakeDemo();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DemoInquiryScreen(
          repository: fake,
          initialRecord: fake.row('queued'),
          liveActivityService: const PatientInquiryLiveActivity(channel: channel),
          draft: InquiryDraft(
            medicineItems: const [InquiryMedicineItem(displayName: 'Test medicine')],
            radiusMeters: 1000,
            location: const EphemeralLocation(latitude: 37, longitude: 127),
          ),
          pharmacies: const [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Inquiry received'), findsOneWidget);
    final toggle = find.byKey(const Key('live-activity-medicine-toggle'));
    await tester.scrollUntilVisible(toggle, 150);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(find.text('Show medicine name in Live Activity'), findsOneWidget);
    expect(find.textContaining('Others may see it on your Lock Screen'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('What you can do now'), 150);
    expect(find.textContaining('has not checked your inquiry yet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
  });
  testWidgets('submitted receipt back skips input routes and displays four states', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final nav = GlobalKey<NavigatorState>();
    final record = DemoInquiry(
      id: 'complete',
      pharmacyName: '선택 약국',
      status: 'responded',
      expiresAt: DateTime(2099),
      respondedAt: DateTime(2026),
      responseExpiresAt: DateTime(2099),
      responses: const [
        DemoMedicineResponse(name: '약 A', status: 'available'),
        DemoMedicineResponse(name: '약 B', status: 'consultation_possible'),
        DemoMedicineResponse(name: '약 C', status: 'unavailable'),
        DemoMedicineResponse(name: '약 D', status: 'checking'),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        home: const Scaffold(body: Text('HOME-ROOT')),
      ),
    );
    nav.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('INPUT-STEP'))),
    );
    await tester.pumpAndSettle();
    nav.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => DemoInquiryScreen(
          repository: FakeDemo()..nextResponse = record,
          draft: InquiryDraft(
            medicineItems: const [InquiryMedicineItem(displayName: '약 A')],
            radiusMeters: 1000,
            location: const EphemeralLocation(latitude: 0, longitude: 0),
          ),
          pharmacies: const [],
          initialRecord: record,
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final label in ['원처방약 보유 응답', '동일성분 후보 약사 상담 가능', '보유하지 않음 응답', '확인 필요']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('5초마다 자동으로 확인해요.'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('HOME-ROOT'), findsOneWidget);
    expect(find.text('INPUT-STEP'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Waiting actions open only the selected public phone after a tap', (tester) async {
    final opened = <Uri>[];
    final fake = FakeDemo();
    await mount(
      tester,
      fake,
      initialId: 'b',
      openPhone: (uri) async {
        opened.add(uri);
        return false;
      },
    );
    await tester.tap(find.text('문의 보내기'));
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
    await tester.scrollUntilVisible(find.text('전화로 직접 확인'), 180);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('전화로 직접 확인'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('전화로 직접 확인'));
    await tester.pumpAndSettle();
    expect(opened, [Uri.parse('tel:0212345678')]);
    await tester.scrollUntilVisible(find.textContaining('전화 앱을 열지 못했어요'), -180);
    expect(find.textContaining('표시된 번호로 직접 확인'), findsOneWidget);
    expect(fake.sends, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('A pharmacy with no public number has no call action', (tester) async {
    await mount(tester, FakeDemo(), initialId: 'a');
    await tester.tap(find.text('문의 보내기'));
    await tester.pumpAndSettle();
    expect(find.text('전화로 직접 확인'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Choosing another pharmacy returns without sending another inquiry', (tester) async {
    final fake = FakeDemo();
    var choseAnother = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => DemoInquiryScreen(
                  repository: fake,
                  initialPharmacyId: 'a',
                  onChooseAnotherPharmacy: () => choseAnother = true,
                  draft: InquiryDraft(
                    medicineItems: const [InquiryMedicineItem(displayName: '약품')],
                    radiusMeters: 1000,
                    location: const EphemeralLocation(latitude: 37, longitude: 127),
                  ),
                  pharmacies: const [
                    InquiryPharmacy(
                      id: 'a',
                      displayName: '첫 약국',
                      address: '주소',
                      distanceMeters: 100,
                    ),
                  ],
                ),
              ),
            ),
            child: const Text('열기'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('문의 보내기'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('다른 약국 선택하기'), 180);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('다른 약국 선택하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('다른 약국 선택하기'));
    await tester.pumpAndSettle();
    expect(choseAnother, isTrue);
    expect(fake.sends, 1);
    expect(find.text('열기'), findsOneWidget);
  });

  testWidgets('Success feedback follows persistence once, never failure or polling', (
    tester,
  ) async {
    final fake = FakeDemo()..fail = true;
    final haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments as String);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await mount(tester, fake, initialId: 'b');
    await tester.tap(find.text('문의 보내기'));
    await tester.pumpAndSettle();
    expect(find.byType(InquiryReceiptHero), findsNothing);
    expect(haptics, isEmpty);
    fake.fail = false;
    await tester.tap(find.text('문의 보내기'));
    await tester.pumpAndSettle();
    expect(find.byType(InquiryReceiptHero), findsOneWidget);
    expect(haptics, ['HapticFeedbackType.mediumImpact']);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(haptics, ['HapticFeedbackType.mediumImpact']);
    await tester.pumpWidget(const SizedBox());
  });

  for (final dark in [false, true]) {
    testWidgets('Receipt fits 320px and doubled text in dark=$dark', (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await mount(tester, FakeDemo(), initialId: 'b', dark: dark, textScale: 2);
      await tester.tap(find.text('문의 보내기'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('수신 상태 다시 확인'), 200);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Map selection carries into confirmation and receipt without reselection', (
    tester,
  ) async {
    final fake = FakeDemo();
    await mount(tester, fake, initialId: 'b');
    expect(find.text('문의할 약국을 선택해 주세요'), findsNothing);
    expect(find.text('첫 약국'), findsNothing);
    expect(find.text('선택 약국'), findsOneWidget);
    await tester.tap(find.text('문의 보내기'));
    await tester.pumpAndSettle();
    expect(fake.target, 'b');
    expect(fake.sends, 1);
    expect(find.text('문의가 접수됐어요'), findsOneWidget);
    expect(find.textContaining('https://yakri-demo'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Polls staff responses and marks stale responses for reconfirmation', (tester) async {
    final fake = FakeDemo();
    await mount(tester, fake);
    await tester.tap(find.text('첫 약국'));
    await tester.pump();
    await tester.tap(find.text('문의 보내기'));
    await tester.pumpAndSettle();
    fake.nextResponse = DemoInquiry(
      id: 'demo-id',
      pharmacyName: '선택 약국',
      status: 'responded',
      expiresAt: DateTime(2099),
      respondedAt: DateTime(2000),
      responseExpiresAt: DateTime(2000),
      responses: const [DemoMedicineResponse(name: '약품', status: 'available')],
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('담당자의 응답이 도착했어요'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('응답 만료 · 재확인 필요'), 180);
    await tester.pumpAndSettle();
    expect(find.text('응답 만료 · 재확인 필요'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });
  testWidgets('Requires explicit pharmacy selection and shows actual persisted receipt', (
    tester,
  ) async {
    final fake = FakeDemo();
    await mount(tester, fake);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await tester.tap(find.text('선택 약국'));
    await tester.pump();
    await tester.ensureVisible(find.text('문의 보내기'));
    await tester.tap(find.text('문의 보내기'));
    await tester.pumpAndSettle();
    expect(fake.target, 'b');
    expect(fake.sends, 1);
    expect(find.text('문의 접수 완료 · 수신 확인 대기'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('수신 상태 다시 확인'), 150);
    await tester.pumpAndSettle();
    fake.nextResponse = fake.row('received');
    await tester.tap(find.text('수신 상태 다시 확인'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('수신 확인 완료'), -200);
    expect(find.text('수신 확인 완료'), findsOneWidget);
    expect(find.text('문의 취소'), findsNothing);
  });
  testWidgets('Cancel and save errors are visible', (tester) async {
    final fake = FakeDemo()..fail = true;
    await mount(tester, fake);
    await tester.tap(find.text('첫 약국'));
    await tester.pump();
    await tester.ensureVisible(find.text('문의 보내기'));
    await tester.tap(find.text('문의 보내기'));
    await tester.pumpAndSettle();
    expect(find.text('다시 시도해 주세요'), findsOneWidget);
    fake.fail = false;
    await tester.tap(find.text('문의 보내기'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('문의 취소'), 150);
    await tester.tap(find.text('문의 취소'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('문의가 취소됐어요'), -300);
    expect(find.text('문의가 취소됐어요'), findsOneWidget);
  });
  testWidgets('Late save after leaving screen does not update disposed state', (tester) async {
    final fake = FakeDemo()..pending = Completer();
    await mount(tester, fake);
    await tester.tap(find.text('첫 약국'));
    await tester.pump();
    await tester.ensureVisible(find.text('문의 보내기'));
    await tester.tap(find.text('문의 보내기'));
    await tester.pump();
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    fake.pending!.complete(fake.row('queued'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
