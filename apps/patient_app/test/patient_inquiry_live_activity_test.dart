import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/services/patient_inquiry_live_activity.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/patient-live-activity');
  final calls = <MethodCall>[];
  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        calls.add(call);
        return true;
      },
    );
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    );
  });
  test('sends only verified phase and distinguishes simulated responses', () async {
    final now = DateTime.now();
    final cases = [
      (
        DemoInquiry(
          id: 'private-id',
          pharmacyName: 'private-name',
          status: 'queued',
          expiresAt: now.add(const Duration(hours: 1)),
        ),
        'waiting',
      ),
      (
        DemoInquiry(
          id: 'id',
          pharmacyName: 'private',
          status: 'received',
          expiresAt: now.add(const Duration(hours: 1)),
        ),
        'received',
      ),
      (
        DemoInquiry(
          id: 'id',
          pharmacyName: 'private',
          status: 'responded',
          responseExpiresAt: now.add(const Duration(hours: 1)),
          expiresAt: now,
          responseOrigin: 'demo_auto',
        ),
        'answered_demo',
      ),
      (
        DemoInquiry(
          id: 'id',
          pharmacyName: 'private',
          status: 'responded',
          responseExpiresAt: now.add(const Duration(hours: 1)),
          expiresAt: now,
        ),
        'answered',
      ),
      (
        DemoInquiry(id: 'id', pharmacyName: 'private', status: 'cancelled', expiresAt: now),
        'cancelled',
      ),
      (
        DemoInquiry(
          id: 'id',
          pharmacyName: 'private',
          status: 'queued',
          expiresAt: now.subtract(const Duration(seconds: 1)),
        ),
        'expired',
      ),
      (
        DemoInquiry(id: 'id', pharmacyName: 'private', status: 'responded', expiresAt: now),
        'unavailable',
      ),
    ];
    for (final (record, expected) in cases) {
      await const PatientInquiryLiveActivity(channel: channel).update(record);
      expect(calls.last.method, 'patientUpdate');
      final arguments = calls.last.arguments as Map<Object?, Object?>;
      expect(arguments['phase'], expected);
      expect(arguments.keys, everyElement(isIn(['phase', 'validUntilMillis'])));
      if (expected == 'waiting' || expected == 'received') {
        expect(arguments['validUntilMillis'], record.expiresAt.millisecondsSinceEpoch);
      }
      if (expected == 'answered' || expected == 'answered_demo') {
        expect(arguments['validUntilMillis'], record.responseExpiresAt!.millisecondsSinceEpoch);
      }
    }
  });
  test('medicine names remain private unless explicitly enabled', () async {
    final record = DemoInquiry(
      id: 'id',
      pharmacyName: 'private',
      status: 'queued',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
    const service = PatientInquiryLiveActivity(channel: channel);
    await service.update(record, medicineNames: ['가상약 A', '가상약 B']);
    expect((calls.last.arguments as Map).containsKey('medicineSummary'), isFalse);
    await service.update(record, medicineNames: ['가상약 A', '가상약 B', '가상약 C'], showMedicine: true);
    expect((calls.last.arguments as Map)['medicineSummary'], '가상약 A 외 2개');
    expect(calls.last.arguments.toString(), isNot(contains('가상약 B')));
    await service.update(record, medicineNames: ['가상약 A'], showMedicine: true);
    expect((calls.last.arguments as Map)['medicineSummary'], '가상약 A');
    await service.update(record, medicineNames: ['가상약 A'], showMedicine: false);
    expect((calls.last.arguments as Map).containsKey('medicineSummary'), isFalse);
  });
  test('stop is separate from staff activity', () async {
    await const PatientInquiryLiveActivity(channel: channel).stop();
    expect(calls.single.method, 'patientStop');
  });
}
