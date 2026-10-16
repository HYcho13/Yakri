import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/services/demo_inquiry_history_loader.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';

Map<String, dynamic> row(
  String id,
  String status, {
  String owner = 'owner',
  String expires = '2026-10-17T00:00:00Z',
  String created = '2026-10-16T01:00:00Z',
}) => {
  'id': id,
  'patient_id': owner,
  'pharmacy_name': '테스트 약국',
  'status': status,
  'radius_meters': 1000,
  'created_at': created,
  'expires_at': expires,
  'responded_at': status == 'responded' ? '2026-10-16T01:01:00Z' : null,
  'medicine_items': [
    {'displayName': '테스트정 10mg', 'productCode': 'TEST-CODE', 'strength': '10mg'},
  ],
};
void main() {
  final now = DateTime.utc(2026, 10, 16);
  test('persisted replied inquiry remains in history after response expiry', () async {
    final loader = DemoInquiryHistoryLoader(
      currentUserId: () => 'owner',
      now: () => now,
      readRows: (_) async => [row('a', 'responded', expires: '2026-10-15T00:00:00Z')],
    );
    final result = await loader.load();
    expect(result.single.record.status, InquiryStatus.completed);
    expect(result.single.pharmacyName, '테스트 약국');
    expect(result.single.medicineItems.single.productCode, 'TEST-CODE');
    expect(result.single.record.targetCount, 1);
  });
  test('queued received cancelled and expired are mapped without dropping history', () async {
    final loader = DemoInquiryHistoryLoader(
      currentUserId: () => 'owner',
      now: () => now,
      readRows: (_) async => [
        row('a', 'queued'),
        row('b', 'received'),
        row('c', 'cancelled'),
        row('d', 'queued', expires: '2026-10-15T00:00:00Z'),
      ],
    );
    final entries = await loader.load();
    expect(entries.map((e) => e.record.status), [
      InquiryStatus.open,
      InquiryStatus.open,
      InquiryStatus.cancelled,
      InquiryStatus.expired,
    ]);
  });
  test('signed-out read makes no request and changed-account result is discarded', () async {
    String? owner;
    final pending = Completer<List<Map<String, dynamic>>>();
    var calls = 0;
    final loader = DemoInquiryHistoryLoader(
      currentUserId: () => owner,
      readRows: (_) {
        calls++;
        return pending.future;
      },
    );
    expect(await loader.load(), isEmpty);
    expect(calls, 0);
    owner = 'owner';
    final reading = loader.load();
    owner = 'other';
    pending.complete([row('a', 'responded')]);
    expect(await reading, isEmpty);
  });
  test('owner filter is passed, unrelated rows dropped and newest is first', () async {
    String? requested;
    final loader = DemoInquiryHistoryLoader(
      currentUserId: () => 'owner',
      readRows: (id) async {
        requested = id;
        return [
          row('old', 'queued'),
          row('foreign', 'queued', owner: 'other'),
          row('new', 'responded', created: '2026-10-16T02:00:00Z'),
        ];
      },
    );
    expect((await loader.load()).map((e) => e.record.id), ['new', 'old']);
    expect(requested, 'owner');
  });
  test('connection failure propagates instead of looking like empty history', () async {
    final loader = DemoInquiryHistoryLoader(
      currentUserId: () => 'owner',
      readRows: (_) async => throw Exception('offline'),
    );
    await expectLater(loader.load(), throwsException);
  });
}
