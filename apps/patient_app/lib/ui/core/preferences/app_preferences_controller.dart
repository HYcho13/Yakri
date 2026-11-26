import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/app_preferences_repository.dart';
import 'package:yakri_patient/domain/models/app_preferences.dart';

/// 화면(테마·글자 크기·움직임)과 알림(인앱·푸시) 설정을 앱 전체에 나눠 준다.
class AppPreferencesController extends ChangeNotifier {
  AppPreferencesController(
    this.repository, {
    AppPreferences initial = const AppPreferences(),
    DateTime Function()? clock,
  }) : _preferences = initial,
       _clock = clock ?? DateTime.now;

  final AppPreferencesRepository repository;
  final DateTime Function() _clock;
  AppPreferences _preferences;
  bool _disposed = false;

  AppPreferences get preferences => _preferences;

  static Future<AppPreferencesController> load(AppPreferencesRepository repository) async {
    try {
      return AppPreferencesController(repository, initial: await repository.read());
    } catch (_) {
      return AppPreferencesController(repository);
    }
  }

  /// 화면에는 바로 반영하고, 저장에 실패하면 이전 값으로 되돌린 뒤 오류를 알린다.
  Future<void> update(AppPreferences next) async {
    if (_disposed) return;
    final previous = _preferences;
    _preferences = next;
    notifyListeners();
    try {
      await repository.save(next);
    } catch (_) {
      if (_disposed) return;
      _preferences = previous;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> setChannel(NotificationKind kind, {bool? inApp, bool? push}) {
    final current = _preferences.channel(kind);
    final next = current.copyWith(inApp: inApp, push: push);
    final channels = {..._preferences.channels, kind: next};
    var updated = _preferences.copyWith(channels: channels);
    if (kind == NotificationKind.marketing) {
      final consented = next.inApp || next.push;
      updated = consented
          ? updated.copyWith(marketingConsentAt: _preferences.marketingConsentAt ?? _clock())
          : updated.copyWith(clearMarketingConsent: true);
    }
    return update(updated);
  }

  /// 이 종류의 알림을 앱 사용 중 화면 위로 띄울지.
  bool showsInApp(NotificationKind kind) => _preferences.channel(kind).inApp;

  /// 지금 이 종류를 푸시로 보내도 되는지. 광고성은 야간 제한을 함께 본다.
  bool allowsPush(NotificationKind kind, {DateTime? at}) {
    if (!_preferences.channel(kind).push) return false;
    if (kind != NotificationKind.marketing || !_preferences.quietMarketingAtNight) return true;
    final hour = (at ?? _clock()).hour;
    return hour >= 8 && hour < 21;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class AppPreferencesScope extends InheritedNotifier<AppPreferencesController> {
  const AppPreferencesScope({
    required AppPreferencesController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static AppPreferencesController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppPreferencesScope>()?.notifier;

  /// 설정한 글자 크기와 움직임 줄이기를 하위 화면의 MediaQuery에 반영한다.
  static Widget applyTo(BuildContext context, AppPreferences preferences, Widget child) {
    final media = MediaQuery.of(context);
    final base = media.textScaler.scale(1);
    return MediaQuery(
      data: media.copyWith(
        textScaler: TextScaler.linear(base * preferences.textSize.scale),
        disableAnimations: media.disableAnimations || preferences.reduceMotion,
      ),
      child: child,
    );
  }
}
