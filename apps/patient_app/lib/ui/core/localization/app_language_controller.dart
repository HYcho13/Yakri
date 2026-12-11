import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/app_language_repository.dart';
import 'package:yakri_patient/domain/models/app_language.dart';

class AppLanguageController extends ChangeNotifier {
  AppLanguageController(this.repository, {AppLanguage initial = AppLanguage.korean})
    : _language = initial;
  final AppLanguageRepository repository;
  AppLanguage _language;
  AppLanguage get language => _language;
  bool _disposed = false;
  bool saving = false;
  Locale? get locale => switch (language) {
    AppLanguage.system => null,
    AppLanguage.korean => const Locale('ko'),
    AppLanguage.english => const Locale('en'),
  };
  static Locale resolve(Locale? device) => Locale(device?.languageCode == 'ko' ? 'ko' : 'en');
  static Future<AppLanguageController> load(
    AppLanguageRepository repository, {
    AppLanguage? initialOverride,
  }) async {
    if (initialOverride != null) {
      return AppLanguageController(repository, initial: initialOverride);
    }
    AppLanguage initial;
    try {
      initial = await repository.read();
    } catch (_) {
      initial = AppLanguage.korean;
    }
    return AppLanguageController(repository, initial: initial);
  }

  Future<void> select(AppLanguage next) async {
    if (_disposed || saving || next == language) return;
    saving = true;
    notifyListeners();
    try {
      await repository.save(next);
      _language = next;
    } finally {
      saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class AppLanguageScope extends InheritedNotifier<AppLanguageController> {
  const AppLanguageScope({
    required AppLanguageController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);
  static AppLanguageController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLanguageScope>()?.notifier;
}
