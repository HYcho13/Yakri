import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/l10n/app_localizations.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_brand_lockup.dart';
import 'package:yakri_patient/ui/features/auth/views/auth_screen.dart';

import '../../../../support/fakes.dart';

Future<void> mountSignup(
  WidgetTester tester, {
  String language = 'ko',
  bool dark = false,
  double scale = 1,
  bool reduced = false,
}) async {
  final auth = FakeAuthRepository();
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: dark ? YakriTheme.dark : YakriTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale), disableAnimations: reduced),
        child: child!,
      ),
      home: AuthScreen(repository: auth, agreementRepository: FakeAgreementRepository()),
    ),
  );
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.byKey(const Key('auth-mode-link')),
    250,
    scrollable: find
        .descendant(of: find.byKey(const Key('auth-scroll')), matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('auth-mode-link')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('auth-mode-link')));
  await tester.pumpAndSettle();
  final controller = tester
      .widget<SingleChildScrollView>(find.byKey(const Key('auth-scroll')))
      .controller!;
  controller.jumpTo(0);
  await tester.pumpAndSettle();
}

AnimatedOpacity compactOpacity(WidgetTester tester) =>
    tester.widget<AnimatedOpacity>(find.byKey(const Key('auth-compact-brand-opacity')));

void main() {
  for (final language in ['ko', 'en']) {
    testWidgets('Body and compact brand follow the $language locale', (tester) async {
      await mountSignup(tester, language: language);
      final name = language == 'ko' ? '약리' : 'YakRi';
      expect(
        find.descendant(of: find.byType(YakriBrandLockup), matching: find.text(name)),
        findsNWidgets(2),
      );
      expect(
        find.text(language == 'ko' ? '이메일로 약리를 시작하세요.' : '이메일로 YakRi를 시작하세요.'),
        findsOneWidget,
      );
      expect(compactOpacity(tester).opacity, 0);
      final controller = tester
          .widget<SingleChildScrollView>(find.byKey(const Key('auth-scroll')))
          .controller!;
      controller.jumpTo(100);
      await tester.pump();
      expect(compactOpacity(tester).opacity, 1);
      await tester.pump(const Duration(milliseconds: 60));
      final fade = tester.widget<FadeTransition>(
        find.descendant(
          of: find.byKey(const Key('auth-compact-brand-opacity')),
          matching: find.byType(FadeTransition),
        ),
      );
      expect(fade.opacity.value, greaterThan(0));
      expect(fade.opacity.value, lessThan(1));
      await tester.pumpAndSettle();
      final brandCenter = tester.getCenter(find.byKey(const Key('auth-compact-brand')));
      expect(
        brandCenter.dx,
        closeTo(tester.view.physicalSize.width / tester.view.devicePixelRatio / 2, 1),
      );
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      expect(compactOpacity(tester).opacity, 0);
      expect(tester.takeException(), isNull);
    });
  }

  for (final dark in [false, true]) {
    testWidgets('Scroll brand fits 320px and 2x text in dark=$dark', (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await mountSignup(tester, dark: dark, scale: 2);
      final controller = tester
          .widget<SingleChildScrollView>(find.byKey(const Key('auth-scroll')))
          .controller!;
      controller.jumpTo(120);
      await tester.pumpAndSettle();
      expect(compactOpacity(tester).opacity, 1);
      final image = tester.widget<Image>(find.byKey(const Key('auth-compact-brand-icon')));
      expect((image.image as ResizeImage).imageProvider, isA<AssetImage>());
      expect(
        ((image.image as ResizeImage).imageProvider as AssetImage).assetName,
        dark ? 'assets/images/app_icon_dark.png' : 'assets/images/app_icon_light.png',
      );
      await tester.tap(find.byTooltip('로그인으로 돌아가기'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('auth-compact-brand')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Reduced motion removes the brand transition duration', (tester) async {
    await mountSignup(tester, reduced: true);
    final controller = tester
        .widget<SingleChildScrollView>(find.byKey(const Key('auth-scroll')))
        .controller!;
    controller.jumpTo(100);
    await tester.pumpAndSettle();
    expect(compactOpacity(tester).opacity, 1);
    expect(compactOpacity(tester).duration, Duration.zero);
    expect(
      tester.widget<AnimatedSlide>(find.byKey(const Key('auth-compact-brand-slide'))).duration,
      Duration.zero,
    );
  });
}
