import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/app/yakri_app.dart';
import 'package:yakri_patient/ui/features/splash/views/splash_screen.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('Yakri home exposes the primary search actions', (tester) async {
    await tester.pumpWidget(_testApp());

    expect(find.text('처방전 촬영하기'), findsOneWidget);
    expect(find.text('약품명 직접 검색'), findsOneWidget);
    expect(find.textContaining('최종 조제'), findsOneWidget);
  });

  testWidgets('direct medicine search reaches distance-ordered responses', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_testApp(signedIn: true));

    await tester.tap(find.byKey(const Key('direct-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('medicine-name-field')),
      '타이레놀정 500mg',
    );
    await tester.tap(find.byKey(const Key('start-inquiry-button')));
    await tester.pumpAndSettle();

    expect(find.text('3곳이 응답했어요'), findsOneWidget);
    expect(find.text('한길약국'), findsOneWidget);
    expect(find.text('늘봄온누리약국'), findsOneWidget);
    expect(find.textContaining('거리순'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('한길약국')).dy,
      lessThan(tester.getTopLeft(find.text('늘봄온누리약국')).dy),
    );
    expect(
      tester.getTopLeft(find.text('늘봄온누리약국')).dy,
      lessThan(tester.getTopLeft(find.text('대림메디약국')).dy),
    );
    expect(
      find.text('약국 직접 응답'),
      findsNWidgets(3),
      reason: '응답 3건 모두 자동 판정이 아닌 약국 직접 응답 출처가 표시돼야 함',
    );
    expect(find.text('원처방약 있음'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('거리 순위 1위')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets(
    'prescription review directly starts inquiry and reaches responses',
    (tester) async {
      await tester.pumpWidget(_testApp(signedIn: true));

      await tester.tap(find.byKey(const Key('prescription-search-button')));
      await tester.pumpAndSettle();

      expect(find.text('타이레놀정 500mg'), findsOneWidget);
      expect(find.textContaining('OCR 연결 전'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm-prescription-button')));
      await tester.pumpAndSettle();

      expect(find.text('3곳이 응답했어요'), findsOneWidget);
      expect(find.text('한길약국'), findsOneWidget);
      expect(find.text('늘봄온누리약국'), findsOneWidget);
      expect(find.textContaining('거리순'), findsOneWidget);
    },
  );

  testWidgets('prescription review allows editing medicine name', (tester) async {
    await tester.pumpWidget(_testApp(signedIn: true));

    await tester.tap(find.byKey(const Key('prescription-search-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('edit-prescription-medicine-button')));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '타이레놀정 500mg'), findsOneWidget);
  });

  testWidgets('splash finishes before the home screen is mounted', (tester) async {
    await tester.pumpWidget(
      _testApp(signedIn: true, showSplash: true),
    );

    expect(find.byKey(const Key('yakri-splash')), findsOneWidget);
    expect(find.byKey(const Key('splash-wordmark')), findsOneWidget);
    expect(find.text('처방전 촬영하기'), findsNothing);

    for (var frame = 0; frame < 12; frame += 1) {
      await tester.pump(const Duration(milliseconds: 150));
      final splashCount = find.byKey(const Key('yakri-splash')).evaluate().length;
      final homeCount = find.text('처방전 촬영하기').evaluate().length;
      expect(splashCount + homeCount, 1);
    }

    expect(find.byKey(const Key('yakri-splash')), findsNothing);
    expect(find.text('처방전 촬영하기'), findsOneWidget);
  });

  testWidgets('reduced motion completes the splash quickly', (tester) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: SplashScreen(onFinished: () => finished = true),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 300));

    expect(finished, isTrue);
  });

  testWidgets('first launch onboarding completes before home is mounted', (
    tester,
  ) async {
    final onboardingRepository = FakeOnboardingRepository(completed: false);
    final authRepository = FakeAuthRepository();
    addTearDown(authRepository.dispose);

    await tester.pumpWidget(
      YakriApp(
        authRepository: authRepository,
        agreementRepository: FakeAgreementRepository(),
        onboardingRepository: onboardingRepository,
        showSplash: false,
        showOnboarding: true,
      ),
    );

    expect(find.byKey(const Key('yakri-onboarding')), findsOneWidget);
    expect(find.text('처방전 촬영하기'), findsNothing);

    await tester.tap(find.byKey(const Key('onboarding-next-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding-next-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding-next-button')));
    await tester.pumpAndSettle();

    expect(onboardingRepository.completed, isTrue);
    expect(find.text('처방전 촬영하기'), findsOneWidget);
  });

  testWidgets('guest is asked to sign in only when sending an inquiry', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp());

    await tester.tap(find.byKey(const Key('direct-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('medicine-name-field')),
      '타이레놀정 500mg',
    );
    await tester.tap(find.byKey(const Key('start-inquiry-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('auth-screen')), findsOneWidget);
    expect(find.textContaining('문의 내용을 안전하게'), findsOneWidget);

    await tester.tap(find.text('지금은 둘러보기'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('medicine-name-field')), findsOneWidget);
    expect(find.text('타이레놀정 500mg'), findsOneWidget);
  });

  testWidgets('successful login continues the pending inquiry', (tester) async {
    await tester.pumpWidget(_testApp());

    await tester.tap(find.byKey(const Key('direct-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('medicine-name-field')),
      '타이레놀정 500mg',
    );
    await tester.tap(find.byKey(const Key('start-inquiry-button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('auth-email-field')),
      'daoul@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-field')),
      'safe-password',
    );
    await tester.tap(find.byKey(const Key('auth-submit-button')));
    await tester.pumpAndSettle();

    expect(find.text('3곳이 응답했어요'), findsOneWidget);
    expect(find.text('한길약국'), findsOneWidget);
  });

  testWidgets('sign-up stores required agreements before continuing inquiry', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final agreementRepository = FakeAgreementRepository(accepted: false);
    await tester.pumpWidget(
      _testApp(agreementRepository: agreementRepository),
    );

    await tester.tap(find.byKey(const Key('direct-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('medicine-name-field')),
      '타이레놀정 500mg',
    );
    await tester.tap(find.byKey(const Key('start-inquiry-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('회원가입'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('auth-email-field')),
      'daoul@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-field')),
      'safe-password',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-confirmation-field')),
      'safe-password',
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('service-terms-checkbox')),
        matching: find.byType(Checkbox),
      ),
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('privacy-policy-checkbox')),
        matching: find.byType(Checkbox),
      ),
    );
    await tester.tap(find.byKey(const Key('auth-submit-button')));
    await tester.pumpAndSettle();

    expect(agreementRepository.acceptanceCount, 1);
    expect(find.text('3곳이 응답했어요'), findsOneWidget);
  });

  testWidgets('signed-in user accepts current agreements before inquiry', (
    tester,
  ) async {
    final agreementRepository = FakeAgreementRepository(accepted: false);
    await tester.pumpWidget(
      _testApp(
        signedIn: true,
        agreementRepository: agreementRepository,
      ),
    );

    await tester.tap(find.byKey(const Key('direct-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('medicine-name-field')),
      '타이레놀정 500mg',
    );
    await tester.tap(find.byKey(const Key('start-inquiry-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('agreement-screen')), findsOneWidget);
    expect(find.text('3곳이 응답했어요'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('required-service-terms-checkbox')),
        matching: find.byType(Checkbox),
      ),
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('required-privacy-policy-checkbox')),
        matching: find.byType(Checkbox),
      ),
    );
    await tester.tap(find.byKey(const Key('agreement-submit-button')));
    await tester.pumpAndSettle();

    expect(agreementRepository.accepted, isTrue);
    expect(agreementRepository.acceptanceCount, 1);
    expect(find.text('3곳이 응답했어요'), findsOneWidget);
  });

  testWidgets('email confirmation deep link resumes the pending inquiry', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final authRepository = FakeAuthRepository(verificationRequired: true);
    final agreementRepository = FakeAgreementRepository(accepted: false);
    addTearDown(authRepository.dispose);
    await tester.pumpWidget(
      _testApp(
        authRepository: authRepository,
        agreementRepository: agreementRepository,
      ),
    );

    await tester.tap(find.byKey(const Key('direct-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('medicine-name-field')),
      '타이레놀정 500mg',
    );
    await tester.tap(find.byKey(const Key('start-inquiry-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('회원가입'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('auth-email-field')),
      'daoul@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-field')),
      'safe-password',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-confirmation-field')),
      'safe-password',
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('service-terms-checkbox')),
        matching: find.byType(Checkbox),
      ),
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('privacy-policy-checkbox')),
        matching: find.byType(Checkbox),
      ),
    );
    await tester.tap(find.byKey(const Key('auth-submit-button')));
    await tester.pumpAndSettle();

    expect(find.text('인증 메일을 확인해 주세요'), findsOneWidget);

    authRepository.confirmEmail();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('auth-screen')), findsNothing);
    expect(find.byKey(const Key('agreement-screen')), findsOneWidget);
  });
}

YakriApp _testApp({
  bool signedIn = false,
  bool showSplash = false,
  FakeAuthRepository? authRepository,
  FakeAgreementRepository? agreementRepository,
}) {
  return YakriApp(
    authRepository: authRepository ?? FakeAuthRepository(signedIn: signedIn),
    agreementRepository: agreementRepository ?? FakeAgreementRepository(),
    onboardingRepository: FakeOnboardingRepository(),
    showSplash: showSplash,
    showOnboarding: false,
  );
}
