import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_mark.dart';
import 'package:yakri_patient/ui/features/auth/views/auth_screen.dart';

import '../../../support/fakes.dart';

Future<void> mount(WidgetTester tester, {bool reduced = false, double scale = 1}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: YakriTheme.light,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced, textScaler: TextScaler.linear(scale)),
        child: AuthScreen(
          repository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> toggle(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('auth-mode-link')),
    100,
    scrollable: find
        .descendant(of: find.byKey(const Key('auth-scroll')), matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('auth-mode-link')));
  await tester.pump();
}

void main() {
  testWidgets('Auth brand icon follows live light and dark theme changes', (tester) async {
    tester.binding.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.binding.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        darkTheme: YakriTheme.dark,
        home: AuthScreen(
          repository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 새 로고는 테마와 무관한 벡터 아이콘이라 밝기가 바뀌어도 같은 위젯이 남고 PNG로 바뀌지 않는다.
    void expectVectorIcon() {
      expect(
        tester.widget<YakriAppIcon>(find.byKey(const Key('auth-brand-icon'))),
        isA<YakriAppIcon>(),
      );
      expect(
        find.descendant(of: find.byKey(const Key('auth-brand-icon')), matching: find.byType(Image)),
        findsNothing,
      );
    }

    expectVectorIcon();
    tester.binding.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expectVectorIcon();
    await toggle(tester);
    await tester.pumpAndSettle();
    expectVectorIcon();
    tester.binding.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expectVectorIcon();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mode change animates heading and panel while preserving shared input elements', (
    tester,
  ) async {
    await mount(tester);
    await tester.enterText(find.byKey(const Key('auth-email-field')), 'test@example.com');
    await tester.enterText(find.byKey(const Key('auth-password-field')), 'test-password');
    final emailElement = tester.element(find.byKey(const Key('auth-email-field')));
    await toggle(tester);
    final panel = find.byKey(const Key('auth-sign-up-panel'));
    final start = tester.getSize(panel).height;
    await tester.pump(const Duration(milliseconds: 160));
    final middle = tester.getSize(panel).height;
    final fade = tester.widget<FadeTransition>(
      find.descendant(
        of: find.byKey(const Key('auth-heading-transition')),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fade.opacity.value, greaterThan(0));
    expect(fade.opacity.value, lessThan(1));
    expect(middle, greaterThan(start));
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).height, greaterThan(middle));
    expect(tester.element(find.byKey(const Key('auth-email-field'))), same(emailElement));
    expect(
      tester.widget<TextField>(find.byKey(const Key('auth-email-field'))).controller!.text,
      'test@example.com',
    );
    expect(
      tester.widget<TextField>(find.byKey(const Key('auth-password-field'))).controller!.text,
      'test-password',
    );
    expect(find.byKey(const Key('auth-password-confirmation-field')), findsOneWidget);
    await tester.tap(find.byTooltip('로그인으로 돌아가기'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth-password-confirmation-field')), findsNothing);
    expect(tester.element(find.byKey(const Key('auth-email-field'))), same(emailElement));
  });
  testWidgets('Reduced motion completes signup without an intermediate fade', (tester) async {
    await mount(tester, reduced: true);
    await toggle(tester);
    expect(find.byKey(const Key('auth-password-confirmation-field')), findsOneWidget);
    expect(
      tester
          .widget<FadeTransition>(
            find.descendant(
              of: find.byKey(const Key('auth-heading-transition')),
              matching: find.byType(FadeTransition),
            ),
          )
          .opacity
          .value,
      1,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('Rapid reversing on a small screen does not duplicate fields or overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await mount(tester, scale: 2);
    await toggle(tester);
    await tester.pump(const Duration(milliseconds: 160));
    await tester.tap(find.byTooltip('로그인으로 돌아가기'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth-email-field')), findsOneWidget);
    expect(find.byKey(const Key('auth-password-confirmation-field')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
