import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_expandable_panel.dart';
import 'package:yakri_patient/ui/features/auth/views/auth_screen.dart';

import 'support/fakes.dart';
import 'staff_business_signup_test.dart' show StaffAuth, Verifier;

void main() {
  for (final dark in [false, true]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'role switch smoothly moves fields without reserved gap and preserves input ($dark/$scale)',
        (tester) async {
          tester.view.physicalSize = Size(scale == 1 ? 430 : 320, 932);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final auth = StaffAuth(Verifier());
          addTearDown(auth.dispose);
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? YakriTheme.dark : YakriTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: AuthScreen(repository: auth, agreementRepository: FakeAgreementRepository()),
            ),
          );
          await tester.pumpAndSettle();
          final email = find.byKey(const Key('auth-email-field'));
          final password = find.byKey(const Key('auth-password-field'));
          await tester.enterText(email, 'role@example.com');
          await tester.enterText(password, 'retained-password');
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.ensureVisible(find.text('약국 담당자'));
          await tester.pumpAndSettle();
          final emailElement = tester.element(email);
          final beforeEmail = tester.getTopLeft(email);
          final beforePassword = tester.getTopLeft(password);
          final notice = find.byKey(const Key('auth-role-notice'));
          expect(tester.getSize(notice).height, 0);
          await tester.tap(find.text('약국 담당자'));
          await tester.pump();
          expect(tester.getTopLeft(email), beforeEmail);
          await tester.pump(const Duration(milliseconds: 120));
          final middleHeight = tester.getSize(notice).height;
          final middleEmail = tester.getTopLeft(email);
          final middlePassword = tester.getTopLeft(password);
          expect(middleHeight, greaterThan(0));
          expect(middleEmail.dy, greaterThanOrEqualTo(beforeEmail.dy));
          expect(middlePassword.dy, greaterThanOrEqualTo(beforePassword.dy));
          final opacity = tester.widget<Opacity>(
            find.descendant(of: notice, matching: find.byType(Opacity)),
          );
          expect(opacity.opacity, inExclusiveRange(0, 1));
          await tester.pumpAndSettle();
          expect(tester.getSize(notice).height, greaterThan(middleHeight));
          expect(tester.getTopLeft(email).dy, greaterThanOrEqualTo(middleEmail.dy));
          await tester.tap(find.text('일반 사용자'));
          await tester.pumpAndSettle();
          expect(tester.getSize(notice).height, 0);
          expect(tester.getTopLeft(password), beforePassword);
          expect(tester.element(email), same(emailElement));
          expect(tester.widget<TextField>(email).controller!.text, 'role@example.com');
          expect(tester.widget<TextField>(password).controller!.text, 'retained-password');
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets('role notice respects reduced motion', (tester) async {
    final auth = StaffAuth(Verifier());
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: AuthScreen(repository: auth, agreementRepository: FakeAgreementRepository()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('약국 담당자'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('약국 담당자'));
    await tester.pumpAndSettle();
    final notice = find.byKey(const Key('auth-role-notice'));
    expect(tester.widget<YakriExpandablePanel>(notice).expanded, true);
    expect(tester.getSize(notice).height, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('dragging the role segment bar right and left switches role and preserves input', (
    tester,
  ) async {
    final auth = StaffAuth(Verifier());
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: AuthScreen(repository: auth, agreementRepository: FakeAgreementRepository()),
      ),
    );
    await tester.pumpAndSettle();

    final email = find.byKey(const Key('auth-email-field'));
    final password = find.byKey(const Key('auth-password-field'));
    await tester.enterText(email, 'slide@example.com');
    await tester.enterText(password, 'slide-password');
    FocusManager.instance.primaryFocus?.unfocus();

    final segment = find.byKey(const Key('auth-role-segment'));
    final notice = find.byKey(const Key('auth-role-notice'));
    await tester.ensureVisible(segment);
    await tester.pumpAndSettle();

    expect(tester.widget<YakriExpandablePanel>(notice).expanded, false);
    await tester.drag(segment, const Offset(160, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<YakriExpandablePanel>(notice).expanded, true);
    expect(tester.getSize(notice).height, greaterThan(0));

    await tester.drag(segment, const Offset(-160, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<YakriExpandablePanel>(notice).expanded, false);
    expect(tester.getSize(notice).height, 0);
    expect(tester.widget<TextField>(email).controller!.text, 'slide@example.com');
    expect(tester.widget<TextField>(password).controller!.text, 'slide-password');
    expect(tester.takeException(), isNull);
  });
}
