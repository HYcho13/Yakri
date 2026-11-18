import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

class PendingRequestLimitException implements Exception {
  const PendingRequestLimitException();
}

/// Stores only salted fingerprints and random request IDs, never request bodies.
class PendingDemoRequests {
  PendingDemoRequests({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  static Future<void> _tail = Future.value();
  static const _uuid = Uuid();

  Future<T> _locked<T>(Future<T> Function() action) {
    final operation = _tail.then((_) => action());
    _tail = operation.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return operation;
  }

  Future<Map<String, dynamic>> _read(String key) async {
    final raw = await _storage.read(key: key);
    if (raw == null) return {'salt': _uuid.v4(), 'requests': <dynamic>[]};
    final state = jsonDecode(raw);
    if (state is! Map<String, dynamic> || state['salt'] is! String || state['requests'] is! List) {
      throw const FormatException('Invalid saved request state');
    }
    return state;
  }

  Future<({String id, String token})> requestId(String ownerId, Map<String, Object> payload) =>
      _locked(() async {
        final key = 'demo-request-v2:$ownerId';
        final state = await _read(key);
        // GPS is ephemeral and may drift between attempts; it is not request identity.
        final identity = Map<String, Object>.from(payload)
          ..remove('requested_latitude')
          ..remove('requested_longitude');
        final digest = sha256
            .convert(utf8.encode('${state['salt']}${jsonEncode(identity)}'))
            .toString();
        final requests = state['requests'] as List;
        for (final item in requests) {
          if (item is! Map ||
              item['digest'] is! String ||
              item['id'] is! String ||
              item['token'] is! String) {
            throw const FormatException('Invalid saved request entry');
          }
          if (item['digest'] == digest) {
            return (id: item['id'] as String, token: item['token'] as String);
          }
        }
        if (requests.length >= 50) throw const PendingRequestLimitException();
        final id = _uuid.v4();
        final token = _uuid.v4();
        requests.add({'digest': digest, 'id': id, 'token': token});
        await _storage.write(key: key, value: jsonEncode(state));
        return (id: id, token: token);
      });

  Future<void> attachResult(String ownerId, String id, String inquiryId) => _locked(() async {
    final key = 'demo-request-v2:$ownerId';
    final state = await _read(key);
    final requests = state['requests'] as List;
    final item = requests
        .whereType<Map<dynamic, dynamic>>()
        .where((r) => r['id'] == id)
        .firstOrNull;
    if (item == null) throw StateError('Pending request missing');
    item['result'] = inquiryId;
    await _storage.write(key: key, value: jsonEncode(state));
  });

  Future<void> clearOwner(String ownerId) =>
      _locked(() => _storage.delete(key: 'demo-request-v2:$ownerId'));

  Future<void> acknowledge(String ownerId, String inquiryId) => _locked(() async {
    final key = 'demo-request-v2:$ownerId';
    final state = await _read(key);
    (state['requests'] as List).removeWhere(
      (entry) => entry is Map && entry['result'] == inquiryId,
    );
    await _storage.write(key: key, value: jsonEncode(state));
  });
}
