import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakri_patient/app/yakri_app.dart';
import 'package:yakri_patient/data/repositories/app_language_repository.dart';
import 'package:yakri_patient/domain/models/app_language.dart';
import 'package:yakri_patient/ui/core/localization/app_language_controller.dart';
import 'package:yakri_patient/ui/features/settings/views/app_language_screen.dart';

import 'support/fakes.dart';

class _FailingRepository extends MemoryAppLanguageRepository {
  @override
  Future<void> save(AppLanguage language) async => throw StateError('storage unavailable');
}

YakriApp app(AppLanguageController controller, {bool splash = false}) => YakriApp(
  languageController: controller,
  authRepository: FakeAuthRepository(signedIn: true),
  agreementRepository: FakeAgreementRepository(),
  medicineCatalogRepository: FakeMedicineCatalogRepository(),
  onboardingRepository: FakeOnboardingRepository(completed: true),
  showSplash: splash,
  showOnboarding: false,
);

void main() {
  test(
    'presentation language overrides the first screen without changing app preferences',
    () async {
      final storage = MemoryAppLanguageRepository(AppLanguage.english);
      final controller = await AppLanguageController.load(
        storage,
        initialOverride: AppLanguage.korean,
      );
      addTearDown(controller.dispose);
      expect(controller.locale, const Locale('ko'));
      expect(storage.language, AppLanguage.english);
      final restored = await AppLanguageController.load(storage);
      addTearDown(restored.dispose);
      expect(restored.locale, const Locale('en'));
    },
  );

  testWidgets('English home and language settings fit 320px with doubled text', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.binding.platformDispatcher.clearTextScaleFactorTestValue);
    final controller = AppLanguageController(
      MemoryAppLanguageRepository(),
      initial: AppLanguage.english,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(app(controller));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('home-settings-button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('App language'), 150);
    await Scrollable.ensureVisible(tester.element(find.text('App language')), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('App language'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('language-korean')), 120);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-korean')));
    await tester.pumpAndSettle();
    expect(find.text('앱 언어'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Language preference reloads and corrupt values fall back to Korean', () async {
    SharedPreferences.setMockInitialValues({});
    const repository = SharedPreferencesAppLanguageRepository();
    expect(await repository.read(), AppLanguage.korean);
    for (final choice in [AppLanguage.english, AppLanguage.korean, AppLanguage.system]) {
      await repository.save(choice);
      final restored = await AppLanguageController.load(repository);
      expect(restored.language, choice);
      restored.dispose();
    }
    SharedPreferences.setMockInitialValues({SharedPreferencesAppLanguageRepository.key: 'unknown'});
    expect(await repository.read(), AppLanguage.korean);
    expect(AppLanguageController.resolve(const Locale('ja')).languageCode, 'en');
  });

  test('Failed persistence keeps the previous language and unlocks retry', () async {
    final controller = AppLanguageController(_FailingRepository());
    addTearDown(controller.dispose);
    await expectLater(controller.select(AppLanguage.english), throwsStateError);
    expect(controller.language, AppLanguage.korean);
    expect(controller.saving, isFalse);
  });

  testWidgets('Settings language selection updates current route and home without re-login', (
    tester,
  ) async {
    final repository = MemoryAppLanguageRepository();
    final controller = AppLanguageController(repository);
    addTearDown(controller.dispose);
    await tester.pumpWidget(app(controller));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-settings-button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('앱 언어'), 120);
    await Scrollable.ensureVisible(tester.element(find.text('앱 언어')), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('앱 언어'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-english')));
    await tester.pumpAndSettle();
    expect(find.text('App language'), findsWidgets);
    expect(controller.language, AppLanguage.english);
    expect(repository.language, AppLanguage.english);
    Navigator.of(tester.element(find.byType(AppLanguageScreen))).pop();
    await tester.pumpAndSettle();
    expect(find.text('My info'), findsWidgets);
    expect(find.text('App language'), findsOneWidget);
    Navigator.of(tester.element(find.text('App language'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('Ask pharmacies'), findsOneWidget);
  });

  for (final choice in [AppLanguage.korean, AppLanguage.english]) {
    testWidgets('Saved $choice applies to the first splash frame', (tester) async {
      final controller = await AppLanguageController.load(MemoryAppLanguageRepository(choice));
      addTearDown(controller.dispose);
      await tester.pumpWidget(app(controller, splash: true));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('splash-wordmark'))).data,
        choice == AppLanguage.korean ? '약리' : 'YakRi',
      );
      await tester.pumpAndSettle();
    });
  }

  testWidgets('System follows device locale changes while manual Korean stays fixed', (
    tester,
  ) async {
    final controller = AppLanguageController(
      MemoryAppLanguageRepository(AppLanguage.system),
      initial: AppLanguage.system,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(app(controller));
    await tester.pumpAndSettle();
    expect(find.text('약리'), findsOneWidget);
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    await tester.pumpAndSettle();
    expect(find.text('Ask pharmacies'), findsOneWidget);
    await controller.select(AppLanguage.korean);
    await tester.pumpAndSettle();
    expect(find.text('약 문의하기'), findsOneWidget);
    tester.binding.platformDispatcher.localesTestValue = const [Locale('ja')];
    await tester.pumpAndSettle();
    expect(find.text('약 문의하기'), findsOneWidget);
    await controller.select(AppLanguage.system);
    await tester.pumpAndSettle();
    expect(find.text('Ask pharmacies'), findsOneWidget);
  });
}
