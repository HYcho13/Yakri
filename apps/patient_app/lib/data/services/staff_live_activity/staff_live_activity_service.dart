import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class StaffLiveActivityStatus {
  const StaffLiveActivityStatus({required this.supported, required this.active});
  final bool supported, active;
}

/// Local iOS display only. No notification token, names or medicine data.
class StaffLiveActivityService {
  const StaffLiveActivityService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('kr.ac.daelim.yakri/staff_live_activity');
  final MethodChannel _channel;
  bool get canUsePlatform => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// iOS calls this only when it grants a background fetch opportunity.
  void setBackgroundRefreshHandler(Future<bool> Function()? handler) {
    if (!canUsePlatform) return;
    _channel.setMethodCallHandler(
      handler == null
          ? null
          : (call) async {
              if (call.method != 'backgroundRefresh') throw MissingPluginException();
              try {
                return await handler();
              } catch (_) {
                return false;
              }
            },
    );
  }

  Future<bool> confirmBackground(DateTime timestamp, int count) async {
    if (!canUsePlatform || count < 0 || count > 50) return false;
    try {
      return await _channel.invokeMethod<bool>('backgroundConfirmed', {
            'epochMillis': timestamp.millisecondsSinceEpoch,
            'pendingCount': count,
          }) ==
          true;
    } on Exception {
      return false;
    }
  }

  Future<StaffLiveActivityStatus> status() async {
    if (!canUsePlatform) return const StaffLiveActivityStatus(supported: false, active: false);
    try {
      final data = await _channel.invokeMapMethod<String, dynamic>('status');
      return StaffLiveActivityStatus(
        supported: data?['supported'] == true,
        active: data?['active'] == true,
      );
    } on MissingPluginException {
      return const StaffLiveActivityStatus(supported: false, active: false);
    } on PlatformException {
      return const StaffLiveActivityStatus(supported: false, active: false);
    }
  }

  Future<bool> start() async {
    if (!canUsePlatform) return false;
    try {
      return await _channel.invokeMethod<bool>('start') == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Call only after this workspace's authorized server query succeeds.
  Future<void> confirmed(DateTime timestamp, int recentUnreceivedCount) async {
    if (!canUsePlatform || recentUnreceivedCount < 0 || recentUnreceivedCount > 50) return;
    try {
      await _channel.invokeMethod<bool>('confirmed', {
        'epochMillis': timestamp.millisecondsSinceEpoch,
        'pendingCount': recentUnreceivedCount,
      });
    } on MissingPluginException {
      /* Older builds do not have this bridge. */
    } on PlatformException {
      /* A display failure must not affect inquiry work. */
    }
  }

  Future<void> invalidate() => _bestEffort('invalidate');
  Future<bool> stop() async {
    if (!canUsePlatform) return false;
    try {
      return await _channel.invokeMethod<bool>('stop').timeout(const Duration(seconds: 2)) == true;
    } on Exception {
      return false;
    }
  }

  Future<void> _bestEffort(String command) async {
    if (!canUsePlatform) return;
    try {
      await _channel.invokeMethod<bool>(command).timeout(const Duration(seconds: 2));
    } on MissingPluginException {
      /* Android and older iOS remain unaffected. */
    } on PlatformException {
      /* Cleanup must never prevent logout. */
    } on Exception {
      /* A suspended native channel must not block logout. */
    }
  }
}
