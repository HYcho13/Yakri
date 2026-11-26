import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakri_patient/domain/models/app_preferences.dart';

abstract interface class AppPreferencesRepository {
  Future<AppPreferences> read();
  Future<void> save(AppPreferences preferences);
}

/// 화면·알림 설정은 계정이 아니라 이 기기에 저장한다.
class SharedPreferencesAppPreferencesRepository implements AppPreferencesRepository {
  const SharedPreferencesAppPreferencesRepository();
  static const key = 'yakri.app_preferences_v1';

  @override
  Future<AppPreferences> read() async {
    final raw = (await SharedPreferences.getInstance()).getString(key);
    if (raw == null) return const AppPreferences();
    try {
      return AppPreferences.fromJson(jsonDecode(raw));
    } on FormatException {
      return const AppPreferences();
    }
  }

  @override
  Future<void> save(AppPreferences preferences) async {
    final stored = await (await SharedPreferences.getInstance()).setString(
      key,
      jsonEncode(preferences.toJson()),
    );
    if (!stored) throw StateError('App preferences were not saved');
  }
}

class MemoryAppPreferencesRepository implements AppPreferencesRepository {
  MemoryAppPreferencesRepository([this.preferences = const AppPreferences()]);
  AppPreferences preferences;

  @override
  Future<AppPreferences> read() async => preferences;

  @override
  Future<void> save(AppPreferences preferences) async => this.preferences = preferences;
}
