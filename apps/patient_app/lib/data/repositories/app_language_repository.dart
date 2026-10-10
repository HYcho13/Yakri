import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakri_patient/domain/models/app_language.dart';

abstract interface class AppLanguageRepository {
  Future<AppLanguage> read();
  Future<void> save(AppLanguage language);
}

class SharedPreferencesAppLanguageRepository implements AppLanguageRepository {
  const SharedPreferencesAppLanguageRepository();
  static const key = 'yakri.app_language';
  @override
  Future<AppLanguage> read() async =>
      AppLanguage.fromStored((await SharedPreferences.getInstance()).getString(key));
  @override
  Future<void> save(AppLanguage language) async {
    if (!await (await SharedPreferences.getInstance()).setString(key, language.name)) {
      throw StateError('Language preference was not saved');
    }
  }
}

class MemoryAppLanguageRepository implements AppLanguageRepository {
  MemoryAppLanguageRepository([this.language = AppLanguage.system]);
  AppLanguage language;
  @override
  Future<AppLanguage> read() async => language;
  @override
  Future<void> save(AppLanguage language) async => this.language = language;
}
