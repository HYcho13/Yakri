import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/services/pending_demo_requests.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  test('retry survives restart and isolates account and payload', () async {
    final first = PendingDemoRequests();
    final payload = <String, Object>{
      'medicine_items': ['Synthetic medicine'],
      'requested_latitude': 37.5,
    };
    final id = await first.requestId('owner-a', payload);
    expect(await PendingDemoRequests().requestId('owner-a', payload), id);
    expect(
      await first.requestId('owner-a', {
        'medicine_items': ['Synthetic medicine'],
        'requested_latitude': 37.9,
      }),
      id,
    );
    expect(await first.requestId('owner-b', payload), isNot(id));
    expect(
      await first.requestId('owner-a', {
        'medicine_items': ['Other'],
      }),
      isNot(id),
    );
    final raw = await const FlutterSecureStorage().read(key: 'demo-request-v2:owner-a');
    expect(raw, isNot(contains('Synthetic medicine')));
    expect(raw, isNot(contains('37.5')));
  });
  test('clears only after the result is acknowledged', () async {
    final store = PendingDemoRequests();
    final payload = <String, Object>{'pharmacy': 'synthetic'};
    final id = await store.requestId('owner', payload);
    await store.attachResult('owner', id.id, 'receipt');
    expect(await PendingDemoRequests().requestId('owner', payload), id);
    await store.acknowledge('owner', 'receipt');
    expect(await store.requestId('owner', payload), isNot(id));
  });
  test('serializes simultaneous requests for the same payload', () async {
    final store = PendingDemoRequests();
    final ids = await Future.wait(List.generate(10, (_) => store.requestId('owner', {'x': 1})));
    expect(ids.toSet(), hasLength(1));
  });
  test('capacity fails closed and explicit clearing preserves other accounts', () async {
    final many = List.generate(
      50,
      (i) => {'digest': 'digest-$i', 'id': 'id-$i', 'token': 'token-$i'},
    );
    FlutterSecureStorage.setMockInitialValues({
      'demo-request-v2:owner': jsonEncode({'salt': 'salt', 'requests': many}),
    });
    final store = PendingDemoRequests();
    final other = await store.requestId('other', {'x': 1});
    await expectLater(
      store.requestId('owner', {'x': 1}),
      throwsA(isA<PendingRequestLimitException>()),
    );
    await store.clearOwner('owner');
    expect(await store.requestId('other', {'x': 1}), other);
    expect(await store.requestId('owner', {'x': 1}), isNot(other));
  });
}
