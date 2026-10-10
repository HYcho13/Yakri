import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';

void main() {
  final now = DateTime.utc(2026, 10, 8, 12);
  DemoInquiry row(String status, {DateTime? expiry, DateTime? response}) => DemoInquiry(
    id: 'a',
    pharmacyName: '검증 약국',
    status: status,
    expiresAt: expiry ?? now.add(const Duration(minutes: 30)),
    responseExpiresAt: response,
  );
  test('Receipt and response are separate waiting phases and expire exactly at deadline', () {
    expect(row('queued').phaseAt(now), DemoInquiryPhase.waitingReceipt);
    expect(row('received').phaseAt(now), DemoInquiryPhase.waitingResponse);
    expect(row('received', expiry: now).phaseAt(now), DemoInquiryPhase.expired);
  });
  test('Current response depends on response deadline, not the old request deadline', () {
    expect(
      row('responded', expiry: now, response: now.add(const Duration(minutes: 10))).phaseAt(now),
      DemoInquiryPhase.responseReady,
    );
    expect(row('responded', response: now).phaseAt(now), DemoInquiryPhase.responseStale);
    expect(row('responded').phaseAt(now), DemoInquiryPhase.responseUnverified);
  });
  test('Cancelled and unknown status never present a current response', () {
    expect(
      row('cancelled', response: now.add(const Duration(days: 1))).phaseAt(now),
      DemoInquiryPhase.cancelled,
    );
    expect(row('unknown').phaseAt(now), DemoInquiryPhase.unavailable);
  });
}
