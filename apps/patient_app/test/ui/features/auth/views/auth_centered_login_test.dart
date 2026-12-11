import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/l10n/app_localizations.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/auth/views/auth_screen.dart';

import '../../../../support/fakes.dart';

void main() {
  for (final language in ['ko', 'en']) {
    testWidgets('Login content is centered with a stacked $language brand', (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = FakeAuthRepository();
      addTearDown(auth.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: YakriTheme.light,
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AuthScreen(repository: auth, agreementRepository: FakeAgreementRepository()),
        ),
      );
      await tester.pumpAndSettle();
      final icon = tester.getRect(find.byKey(const Key('auth-brand-icon')));
      final name = tester.getRect(find.byKey(const Key('auth-brand-name')));
      final footer = tester.getRect(find.byKey(const Key('auth-mode-link')));
      expect(icon.center.dx, closeTo(215, 1));
      expect(name.center.dx, closeTo(215, 1));
      expect(name.top, greaterThan(icon.bottom));
      expect((icon.top + footer.bottom) / 2, closeTo(466, 2));
      final text = tester.widget<Text>(find.byKey(const Key('auth-brand-name')));
      expect(text.data, language == 'ko' ? '약리' : 'YakRi');
      // 로고 글자는 본문과 같은 Pretendard(테마 기본) ExtraBold.
      expect(text.style?.fontFamily, isNull);
      expect(text.style?.fontWeight, FontWeight.w800);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Small screen, large text and keyboard keep the login action reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final auth = FakeAuthRepository();
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(2)),
          child: child!,
        ),
        home: AuthScreen(repository: auth, agreementRepository: FakeAgreementRepository()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('auth-mode-link')));
    await tester.pumpAndSettle();
    final controller = tester
        .widget<SingleChildScrollView>(find.byKey(const Key('auth-scroll')))
        .controller!;
    expect(controller.position.maxScrollExtent, greaterThan(0));
    expect(tester.getRect(find.byKey(const Key('auth-mode-link'))).bottom, lessThanOrEqualTo(308));
    expect(tester.takeException(), isNull);
  });
}
