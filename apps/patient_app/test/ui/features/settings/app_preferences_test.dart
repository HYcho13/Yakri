import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/app/yakri_app.dart';
import 'package:yakri_patient/data/repositories/app_preferences_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_agreement_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_auth_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_medicine_catalog_repository.dart';
import 'package:yakri_patient/domain/models/app_preferences.dart';
import 'package:yakri_patient/ui/core/preferences/app_preferences_controller.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/settings/views/display_settings_screen.dart';
import 'package:yakri_patient/ui/features/settings/views/notification_settings_screen.dart';

import '../../../support/fakes.dart';

class _FailingRepository implements AppPreferencesRepository {
  @override
  Future<AppPreferences> read() async => const AppPreferences();
  @override
  Future<void> save(AppPreferences preferences) => Future.error(StateError('disk full'));
}

Widget _host(AppPreferencesController controller, Widget child) => AppPreferencesScope(
  controller: controller,
  child: MaterialApp(theme: YakriTheme.light, home: child),
);

void main() {
  test('preferences survive a save round trip and fall back on broken data', () {
    final prefs = const AppPreferences().copyWith(
      themeMode: ThemeMode.dark,
      textSize: TextSizeStep.extraLarge,
      reduceMotion: true,
      channels: {
        ...AppPreferences.defaultChannels,
        NotificationKind.order: const ChannelSetting(inApp: false, push: true),
      },
    );
    final restored = AppPreferences.fromJson(prefs.toJson());
    expect(restored.themeMode, ThemeMode.dark);
    expect(restored.textSize, TextSizeStep.extraLarge);
    expect(restored.reduceMotion, isTrue);
    expect(restored.channel(NotificationKind.order).inApp, isFalse);
    expect(restored.channel(NotificationKind.order).push, isTrue);

    final broken = AppPreferences.fromJson({'theme': 'neon', 'channels': 'x'});
    expect(broken.themeMode, ThemeMode.system);
    expect(broken.channel(NotificationKind.marketing).push, isFalse);
    expect(AppPreferences.fromJson(null).textSize, TextSizeStep.normal);
  });

  test('marketing consent is stamped, cleared, and kept quiet at night', () async {
    var now = DateTime(2026, 11, 26, 22);
    final controller = AppPreferencesController(MemoryAppPreferencesRepository(), clock: () => now);
    addTearDown(controller.dispose);
    expect(controller.preferences.channel(NotificationKind.marketing).push, isFalse);

    await controller.setChannel(NotificationKind.marketing, push: true);
    expect(controller.preferences.marketingConsentAt, now);
    expect(controller.allowsPush(NotificationKind.marketing), isFalse, reason: '21시 이후 광고성 푸시 금지');
    expect(controller.allowsPush(NotificationKind.inquiry), isTrue);
    now = DateTime(2026, 11, 27, 9);
    expect(controller.allowsPush(NotificationKind.marketing), isTrue);

    await controller.setChannel(NotificationKind.marketing, push: false);
    expect(controller.preferences.marketingConsentAt, isNull);
  });

  test('a failed save rolls the change back', () async {
    final controller = AppPreferencesController(_FailingRepository());
    addTearDown(controller.dispose);
    await expectLater(
      controller.update(const AppPreferences(themeMode: ThemeMode.dark)),
      throwsStateError,
    );
    expect(controller.preferences.themeMode, ThemeMode.system);
  });

  testWidgets('display settings change theme, text size and motion', (tester) async {
    final controller = AppPreferencesController(MemoryAppPreferencesRepository());
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(393, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(controller, const DisplaySettingsScreen()));

    await tester.tap(find.byKey(const Key('theme-dark')));
    await tester.pump();
    expect(controller.preferences.themeMode, ThemeMode.dark);

    final slider = tester.getRect(find.byKey(const Key('text-size-slider')));
    await tester.tapAt(Offset(slider.right - 26, slider.center.dy));
    await tester.pump();
    expect(controller.preferences.textSize, TextSizeStep.extraLarge);

    await tester.tap(find.byKey(const Key('reduce-motion-switch')));
    await tester.pump();
    expect(controller.preferences.reduceMotion, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('notification settings toggle in-app and push separately', (tester) async {
    final controller = AppPreferencesController(MemoryAppPreferencesRepository());
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(393, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_host(controller, const NotificationSettingsScreen()));

    await tester.tap(find.byKey(const Key('notification-order-in-app')));
    await tester.pump();
    expect(controller.showsInApp(NotificationKind.order), isFalse);
    expect(controller.preferences.channel(NotificationKind.order).push, isTrue);

    await tester.tap(find.byKey(const Key('notification-pharmacy-push')));
    await tester.pump();
    expect(controller.preferences.channel(NotificationKind.pharmacy).push, isTrue);

    await tester.tap(find.byKey(const Key('notification-marketing-push')));
    await tester.pump();
    expect(find.textContaining('혜택·이벤트 수신 동의'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the app applies the saved theme and text size everywhere', (tester) async {
    final controller = AppPreferencesController(
      MemoryAppPreferencesRepository(),
      initial: const AppPreferences(themeMode: ThemeMode.dark, textSize: TextSizeStep.large),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      YakriApp(
        authRepository: const UnavailableAuthRepository(),
        agreementRepository: const UnavailableAgreementRepository(),
        medicineCatalogRepository: const UnavailableMedicineCatalogRepository(),
        onboardingRepository: FakeOnboardingRepository(),
        showSplash: false,
        showOnboarding: false,
        preferencesController: controller,
      ),
    );
    await tester.pumpAndSettle();
    final auth = tester.element(find.byKey(const Key('auth-welcome')));
    expect(Theme.of(auth).brightness, Brightness.dark);
    expect(MediaQuery.textScalerOf(auth).scale(10), closeTo(11.5, .01));

    await controller.update(controller.preferences.copyWith(themeMode: ThemeMode.light));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byKey(const Key('auth-welcome')))).brightness,
      Brightness.light,
    );
  });
}
