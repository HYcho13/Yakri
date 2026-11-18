import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

abstract interface class StaffPushTokenSource {
  bool get configured;
  Future<bool> requestPermission();
  Future<bool> hasPermission();
  Future<String?> token();
  Stream<String> get refreshedTokens;
  Future<void> deleteToken();
}

abstract interface class StaffPushGateway {
  String? get ownerId;
  Stream<String?> get ownerChanges;
  Future<bool> hasPharmacyAccess(String pharmacyId);
  Future<void> register(String ownerId, String pharmacyId, String installationId, String token);
  Future<void> unregister(String ownerId, String installationId);
}

class SupabaseStaffPushGateway implements StaffPushGateway {
  const SupabaseStaffPushGateway(this.client);
  final SupabaseClient client;
  @override
  String? get ownerId => client.auth.currentUser?.id;
  @override
  Stream<String?> get ownerChanges =>
      client.auth.onAuthStateChange.map((event) => event.session?.user.id);
  @override
  Future<bool> hasPharmacyAccess(String pharmacyId) async =>
      await client
          .rpc<Object?>('inventory_access', params: {'selected_pharmacy_id': pharmacyId})
          .timeout(const Duration(seconds: 6)) ==
      true;
  @override
  Future<void> register(
    String ownerId,
    String pharmacyId,
    String installationId,
    String token,
  ) async {
    await client
        .rpc<Object?>(
          'register_staff_push_device',
          params: {
            'selected_pharmacy_id': pharmacyId,
            'expected_owner_id': ownerId,
            'installation_id': installationId,
            'provider': 'fcm',
            'push_token': token,
            'consent': true,
          },
        )
        .timeout(const Duration(seconds: 10));
  }

  @override
  Future<void> unregister(String ownerId, String installationId) async {
    await client
        .rpc<Object?>(
          'unregister_staff_push_device',
          params: {'installation_id': installationId, 'expected_owner_id': ownerId},
        )
        .timeout(const Duration(seconds: 3));
  }
}

/// The device token is never persisted here; only a random installation ID and
/// the explicitly approved pharmacy are stored in the OS secure store.
class StaffPushManager {
  StaffPushManager({required this.source, required this.gateway, FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage() {
    _observedOwner = gateway.ownerId;
    final initialOwner = _observedOwner;
    if (initialOwner != null) _schedulePriorConsentRestore(initialOwner, _generation);
    _authChanges = gateway.ownerChanges.listen((owner) {
      final previous = _observedOwner;
      _observedOwner = owner;
      if (owner == previous) return;
      if (previous == null) {
        if (owner != null) _schedulePriorConsentRestore(owner, _generation);
        return;
      }
      final generation = ++_generation;
      _disablePending = true;
      _confirmed = false;
      final intent = _markDisableIntent(previous);
      unawaited(
        _serial(() => _disableWithIntent(previous, intent)).then<void>(
          (_) {
            if (owner != null) _schedulePriorConsentRestore(owner, generation);
          },
          onError: (Object _, StackTrace stack) {
            // Do not register a new account while the previous FID may still work.
          },
        ),
      );
    });
  }
  final StaffPushTokenSource source;
  final StaffPushGateway gateway;
  final FlutterSecureStorage _storage;
  StreamSubscription<String>? _refresh;
  StreamSubscription<String?>? _authChanges;
  Future<void> _tail = Future.value();
  Future<void> _markTail = Future.value();
  Future<bool>? _restoring;
  String? _restoringOwner;
  int _generation = 0;
  String? _owner, _pharmacy, _installation, _observedOwner;
  bool _confirmed = false;
  bool _disablePending = false;
  bool get disabling => _disablePending;
  bool get confirmed => enabled && _confirmed;
  bool get configured => source.configured;
  bool get enabled => _owner != null && _pharmacy != null;
  String? get enabledPharmacy => _pharmacy;
  String _ownerKey(String owner) => 'yakri-staff-push:$owner';
  static const _installKey = 'yakri-staff-push-installation';
  static const _barrierKey = 'yakri-staff-push-pending-revocation';
  String _optOutKey(String owner) => 'yakri-staff-push-off:$owner';

  Future<T> _serial<T>(Future<T> Function() action) {
    final operation = _tail.then((_) => action());
    _tail = operation.then<void>((_) {}, onError: (Object _, StackTrace stack) {});
    return operation;
  }

  Future<void> _markDisableIntent(String owner) {
    // Start persistence immediately, independent of any in-flight RPC. Marker
    // writes are serialized so an account switch cannot overwrite an older
    // unresolved device revocation.
    final operation = _markTail.then((_) async {
      await _storage.write(key: _optOutKey(owner), value: 'off');
      final pending = await _storage.read(key: _barrierKey);
      if (pending == null) await _storage.write(key: _barrierKey, value: owner);
    });
    _markTail = operation.then<void>((_) {}, onError: (Object _, StackTrace stack) {});
    return operation;
  }

  Future<void> _disableWithIntent(String owner, Future<void> intent) async {
    Object? markerError;
    try {
      await intent;
    } catch (error) {
      markerError = error;
    }
    await _disableNow(owner);
    if (markerError != null) throw StateError('notification_disable_marker_failed');
  }

  Future<void> _disableRevoked(String owner) async {
    _disablePending = true;
    _confirmed = false;
    await _disableWithIntent(owner, _markDisableIntent(owner));
  }

  Future<void> _drainRevocationBarrier() async {
    final pending = await _storage.read(key: _barrierKey);
    if (pending != null) {
      _disablePending = true;
      await _disableNow(pending);
    }
  }

  /// Only storage is read until an explicit prior opt-in for this owner exists.
  /// The generation guard prevents a concurrent new enable/disable being
  /// mistaken for a previous opt-in during the asynchronous storage read.
  void _schedulePriorConsentRestore(String owner, int generation) {
    if (!configured || gateway.ownerId != owner) return;
    unawaited(() async {
      try {
        final raw = await _storage.read(key: _ownerKey(owner));
        final off = await _storage.read(key: _optOutKey(owner));
        if ((raw == null && off == null) ||
            !_current(generation, owner) ||
            (enabled && _owner == owner && !_disablePending)) {
          return;
        }
        await restore();
      } catch (_) {
        // Remains retryable from the workspace; never log a user/device token.
      }
    }());
  }

  Future<String> _installationId() async {
    final value = await _storage.read(key: _installKey);
    if (value != null && Uuid.isValidUUID(fromString: value)) return value;
    final generated = const Uuid().v4();
    await _storage.write(key: _installKey, value: generated);
    return generated;
  }

  bool _current(int generation, String owner) =>
      generation == _generation && gateway.ownerId == owner;

  /// Revoke an in-flight registration after cancellation, before the next
  /// serialized enable/disable is allowed to begin.
  Future<void> _rollbackRegistration(String owner, String installation) => _disableNow(owner);

  /// Call only after the user reads and confirms the opt-in explanation.
  Future<void> enable(String pharmacyId) {
    final generation = ++_generation;
    return _serial(() async {
      if (!configured) throw StateError('notification_provider_not_configured');
      final owner = gateway.ownerId;
      if (owner == null || !await gateway.hasPharmacyAccess(pharmacyId)) {
        throw StateError('notification_scope_required');
      }
      if (!_current(generation, owner)) throw StateError('notification_scope_changed');
      // A prior account's unresolved revocation must finish before this
      // installation can receive messages for a new account.
      await _drainRevocationBarrier();
      if (await _storage.read(key: _optOutKey(owner)) != null) {
        await _disableNow(owner);
      }
      if (!_current(generation, owner)) throw StateError('notification_scope_changed');
      if (!await source.requestPermission()) throw StateError('notification_permission_denied');
      final installation = await _installationId();
      if (!_current(generation, owner)) throw StateError('notification_scope_changed');
      // Save consent before initializing the external FCM registration.
      await _storage.write(
        key: _ownerKey(owner),
        value: jsonEncode({'pharmacy': pharmacyId, 'state': 'pending'}),
      );
      _owner = owner;
      _pharmacy = pharmacyId;
      _installation = installation;
      _confirmed = false;
      _disablePending = false;
      try {
        if (!_current(generation, owner)) throw StateError('notification_scope_changed');
        final token = await source.token();
        if (token == null || token.isEmpty) throw StateError('notification_token_unavailable');
        if (!_current(generation, owner)) throw StateError('notification_scope_changed');
        await gateway.register(owner, pharmacyId, installation, token);
        if (!_current(generation, owner)) throw StateError('notification_scope_changed');
        await _storage.write(
          key: _ownerKey(owner),
          value: jsonEncode({'pharmacy': pharmacyId, 'state': 'confirmed'}),
        );
        if (!_current(generation, owner)) throw StateError('notification_scope_changed');
        _confirmed = true;
        _startRefresh(owner, pharmacyId, installation);
      } catch (_) {
        // Keep pending state when cleanup cannot be confirmed; UI offers retry.
        try {
          await _disableNow(owner);
        } catch (_) {}
        rethrow;
      }
    });
  }

  /// Restores a previously explicit opt-in without triggering a new OS prompt.
  Future<bool> restore() {
    final owner = gateway.ownerId;
    if (owner != null && _owner == owner && _confirmed && !_disablePending) {
      return Future.value(true);
    }
    if (_restoring != null && _restoringOwner == owner) return _restoring!;
    final generation = ++_generation;
    final operation = _serial(() async {
      if (!configured) return false;
      final owner = gateway.ownerId;
      if (owner == null) return false;
      var raw = await _storage.read(key: _ownerKey(owner));
      final off = await _storage.read(key: _optOutKey(owner));
      if ((raw == null && off == null) || !_current(generation, owner)) return false;
      // Prior opt-in is required before any provider/DB operation. A pending
      // revocation is always drained before restoring any account.
      await _drainRevocationBarrier();
      if (!_current(generation, owner)) return false;
      if (await _storage.read(key: _optOutKey(owner)) != null) {
        _disablePending = true;
        await _disableNow(owner);
        return false;
      }
      raw = await _storage.read(key: _ownerKey(owner));
      if (raw == null || !_current(generation, owner)) return false;
      final stored = jsonDecode(raw);
      if (stored is! Map || stored['pharmacy'] is! String) {
        throw const FormatException('Invalid saved consent');
      }
      final pharmacy = stored['pharmacy'] as String;
      _owner = owner;
      _pharmacy = pharmacy;
      _installation = await _storage.read(key: _installKey);
      _confirmed = false;
      if (!await gateway.hasPharmacyAccess(pharmacy) || !await source.hasPermission()) {
        await _disableRevoked(owner);
        return false;
      }
      final token = await source.token();
      final installation = await _installationId();
      if (token == null || token.isEmpty || !_current(generation, owner)) return false;
      await gateway.register(owner, pharmacy, installation, token);
      if (!_current(generation, owner)) {
        await _rollbackRegistration(owner, installation);
        return false;
      }
      await _storage.write(
        key: _ownerKey(owner),
        value: jsonEncode({'pharmacy': pharmacy, 'state': 'confirmed'}),
      );
      if (!_current(generation, owner)) {
        await _disableNow(owner);
        return false;
      }
      _confirmed = true;
      _startRefresh(owner, pharmacy, installation);
      return true;
    });
    _restoring = operation;
    _restoringOwner = owner;
    unawaited(
      operation.then<void>(
        (_) {
          if (identical(_restoring, operation)) {
            _restoring = null;
            _restoringOwner = null;
          }
        },
        onError: (Object _, StackTrace stack) {
          if (identical(_restoring, operation)) {
            _restoring = null;
            _restoringOwner = null;
          }
        },
      ),
    );
    return operation;
  }

  void _startRefresh(String owner, String pharmacy, String installation) {
    unawaited(_refresh?.cancel());
    _owner = owner;
    _pharmacy = pharmacy;
    _installation = installation;
    final generation = _generation;
    _refresh = source.refreshedTokens.listen((token) {
      unawaited(
        _serial(() async {
          if (!_current(generation, owner) || token.isEmpty) return;
          try {
            if (!await gateway.hasPharmacyAccess(pharmacy) || !await source.hasPermission()) {
              ++_generation;
              await _disableRevoked(owner);
              return;
            }
            if (!_current(generation, owner)) return;
            _confirmed = false;
            await _storage.write(
              key: _ownerKey(owner),
              value: jsonEncode({'pharmacy': pharmacy, 'state': 'pending'}),
            );
            if (!_current(generation, owner)) return;
            await gateway.register(owner, pharmacy, installation, token);
            if (!_current(generation, owner)) return;
            await _storage.write(
              key: _ownerKey(owner),
              value: jsonEncode({'pharmacy': pharmacy, 'state': 'confirmed'}),
            );
            if (_current(generation, owner)) _confirmed = true;
          } catch (_) {
            // Keep the opt-in pending and retryable; never log or persist FID.
          }
        }),
      );
    });
  }

  Future<void> _disableNow(String? owner) async {
    await _refresh?.cancel();
    _refresh = null;
    final barrier = await _storage.read(key: _barrierKey);
    if (barrier != null && barrier != owner) await _disableNow(barrier);
    final installation = _installation ?? await _storage.read(key: _installKey);
    final previousConsent = owner == null ? null : await _storage.read(key: _ownerKey(owner));
    final registered = (owner != null && _owner == owner) || previousConsent != null;
    if (previousConsent != null && _owner == null && owner != null) {
      final stored = jsonDecode(previousConsent);
      if (stored is Map && stored['pharmacy'] is String) {
        _owner = owner;
        _pharmacy = stored['pharmacy'] as String;
        _installation = installation;
      }
    }
    if (!registered) {
      if (owner != null) await _storage.delete(key: _optOutKey(owner));
      if (barrier == owner) await _storage.delete(key: _barrierKey);
      _disablePending = false;
      return;
    }
    Object? error;
    if (installation != null && owner != null && owner == gateway.ownerId) {
      try {
        await gateway.unregister(owner, installation);
      } catch (e) {
        error = e;
      }
    }
    if (configured) {
      try {
        await source.deleteToken();
      } catch (e) {
        error ??= e;
      }
    }
    // Keep the opt-in state visible and retryable if either revocation failed.
    if (error != null) throw StateError('notification_disable_incomplete');
    if (owner != null) {
      await _storage.delete(key: _ownerKey(owner));
      await _storage.delete(key: _optOutKey(owner));
    }
    if (barrier == owner) await _storage.delete(key: _barrierKey);
    if (_owner == owner) {
      _owner = null;
      _pharmacy = null;
      _installation = null;
      _confirmed = false;
    }
    _disablePending = false;
  }

  /// The account-deletion backend already removed the server row and session.
  /// Locally revoke the old FCM registration without an authenticated RPC.
  Future<void> clearAfterAccountDeletion(String owner) {
    ++_generation;
    return _serial(() async {
      await _refresh?.cancel();
      _refresh = null;
      final previousConsent = await _storage.read(key: _ownerKey(owner));
      final hadRegistration = _owner == owner || previousConsent != null;
      final current = gateway.ownerId;
      Object? error;
      if (hadRegistration && configured && (current == null || current == owner)) {
        try {
          await source.deleteToken();
        } catch (e) {
          error = e;
        }
      }
      await _storage.delete(key: _ownerKey(owner));
      if (_owner == owner) {
        _owner = null;
        _pharmacy = null;
        _installation = null;
        _confirmed = false;
      }
      if (error != null) throw StateError('notification_local_cleanup_incomplete');
    });
  }

  /// Remove server registration even if pharmacy membership has since expired.
  Future<void> disable() {
    ++_generation;
    final owner = _owner ?? gateway.ownerId;
    if (owner == null) return _serial(() => _disableNow(null));
    _disablePending = true;
    _confirmed = false;
    final intent = _markDisableIntent(owner);
    // Attach an error handler immediately even if an earlier RPC is still in flight.
    unawaited(intent.catchError((Object _) {}));
    return _serial(() => _disableWithIntent(owner, intent));
  }

  void dispose() {
    ++_generation;
    unawaited(_refresh?.cancel());
    unawaited(_authChanges?.cancel());
    _refresh = null;
    _authChanges = null;
  }
}
