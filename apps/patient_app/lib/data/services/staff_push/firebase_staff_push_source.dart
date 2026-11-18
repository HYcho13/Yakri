import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/services/staff_push/staff_push_manager.dart';

/// FCM is opt-in and does not initialize Firebase without an explicit build
/// configuration and a user action (or a previously saved opt-in).
class FirebaseStaffPushSource implements StaffPushTokenSource {
  const FirebaseStaffPushSource();
  static const _enabled = bool.fromEnvironment('YAKRI_ENABLE_STAFF_PUSH', defaultValue: false);
  static const _project = String.fromEnvironment('YAKRI_FCM_PROJECT_ID');
  static const _apiKey = String.fromEnvironment('YAKRI_FCM_API_KEY');
  static const _appId = String.fromEnvironment('YAKRI_FCM_APP_ID');
  static const _sender = String.fromEnvironment('YAKRI_FCM_SENDER_ID');

  @override
  bool get configured =>
      _enabled &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android) &&
      _project.isNotEmpty &&
      _apiKey.isNotEmpty &&
      _appId.isNotEmpty &&
      _sender.isNotEmpty;

  Future<FirebaseMessaging> _messaging() async {
    if (!configured) throw StateError('notification_provider_not_configured');
    FirebaseApp app;
    if (Firebase.apps.isEmpty) {
      app = await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: _apiKey,
          appId: _appId,
          messagingSenderId: _sender,
          projectId: _project,
        ),
      );
    } else {
      app = Firebase.app();
      if (app.options.projectId != _project || app.options.appId != _appId) {
        throw StateError('notification_provider_mismatch');
      }
    }
    return FirebaseMessaging.instance;
  }

  bool _granted(NotificationSettings settings) =>
      settings.authorizationStatus == AuthorizationStatus.authorized ||
      settings.authorizationStatus == AuthorizationStatus.provisional;

  @override
  Future<bool> requestPermission() async {
    final messaging = await _messaging();
    return _granted(await messaging.requestPermission(alert: true, badge: true, sound: true));
  }

  @override
  Future<bool> hasPermission() async =>
      _granted(await (await _messaging()).getNotificationSettings());

  @override
  Future<String?> token() async {
    final messaging = await _messaging();
    try {
      // This runs only following explicit consent or a previously saved opt-in.
      // Android supports manual registration with auto-init always disabled.
      // The iOS plugin currently requests APNs only when auto-init is enabled.
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await messaging.setAutoInitEnabled(true);
        var apns = await messaging.getAPNSToken();
        for (var attempt = 0; apns == null && attempt < 20; attempt++) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          apns = await messaging.getAPNSToken();
        }
        if (apns == null) throw StateError('notification_apns_unavailable');
      } else {
        await messaging.setAutoInitEnabled(false);
      }
      // Subscribe after any auto-init registration and before our explicit
      // registration so an earlier FID cannot mask a later registration event.
      final registered = Completer<String?>();
      final listener = messaging.onRegistered.listen(
        (value) {
          if (!registered.isCompleted && value.isNotEmpty) registered.complete(value);
        },
        onError: (Object _, StackTrace stack) {
          if (!registered.isCompleted) registered.complete(null);
        },
      );
      try {
        await messaging.register();
        final value = await registered.future.timeout(const Duration(seconds: 15));
        if (value == null) throw StateError('notification_token_unavailable');
        // Registration remains valid, but do not let the native SDK silently
        // re-register before the saved opt-out is checked on app restart.
        await messaging.setAutoInitEnabled(false);
        return value;
      } finally {
        await listener.cancel();
      }
    } catch (_) {
      await messaging.setAutoInitEnabled(false);
      rethrow;
    }
  }

  @override
  Stream<String> get refreshedTokens => FirebaseMessaging.instance.onRegistered;

  @override
  Future<void> deleteToken() async {
    if (configured) {
      // Called only for a previous explicit opt-in, including after app restart.
      final messaging = await _messaging();
      await messaging.setAutoInitEnabled(false);
      await messaging.unregister();
    }
  }
}
