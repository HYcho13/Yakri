import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/app/yakri_app.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/auth/views/auth_screen.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_screen.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_setup_screen.dart';
import 'package:yakri_patient/ui/features/splash/views/splash_screen.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('Yakri home exposes the primary search actions', (tester) async {
    await tester.pumpWidget(_testApp());

    expect(find.text('처방전·약봉투 사진으로 찾기'), findsOneWidget);
    expect(find.text('어떤 약을 찾으세요?'), findsOneWidget);
    // 서비스 경계 고지는 홈 상시 노출에서 진입 시 확인 팝업으로 옮겼다.
    // 문의 결과 화면(`live_inquiry_screen.dart`)의 상시 고지는 그대로 유지한다.
    expect(find.textContaining('최종 조제'), findsNothing);
  });

  testWidgets('light app screens force readable dark system status icons', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp());

    final appOverlay = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
    );
    expect(appOverlay.value.statusBarIconBrightness, Brightness.dark);
    expect(appOverlay.value.statusBarBrightness, Brightness.light);
  });

  testWidgets('direct medicine search reaches distance-ordered responses', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_testApp(signedIn: true));

    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('direct-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('medicine-name-field')),
      '타이레놀정 500mg',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('medicine-catalog-TEST-T')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start-inquiry-button')));
    await tester.pumpAndSettle();
    await _advanceInquirySetup(tester);

    expect(find.text('3곳이 응답했어요'), findsOneWidget);
    expect(find.text('한길약국'), findsOneWidget);
    expect(find.text('늘봄온누리약국'), findsOneWidget);
    expect(find.textContaining('가까운 순서'), findsOneWidget);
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

  testWidgets('medicine catalog suggestion replaces the typed product name', (
    tester,
  ) async {
    final catalogRepository = FakeMedicineCatalogRepository(
      results: [
        MedicineCatalogItem(
          productCode: 'TEST-001',
          displayName: '테스트정 500mg',
          ingredientName: '테스트성분',
          manufacturer: '테스트제약',
          category: 'prescription',
          mappingConfidence: 'official',
          dataSource: 'test',
          dataSourceVersion: '2026-09',
          syncedAt: _catalogSyncedAt,
        ),
      ],
    );
    await tester.pumpWidget(
      _testApp(medicineCatalogRepository: catalogRepository),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('direct-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('medicine-name-field')),
      '테스트',
    );
    await tester.pump(const Duration(milliseconds: 320));
    await tester.pump();

    expect(find.text('테스트정 500mg'), findsOneWidget);
    expect(find.textContaining('재고·조제 가능 여부를 뜻하지 않아요'), findsOneWidget);

    final suggestion = find.byKey(const Key('medicine-catalog-TEST-001'));
    await tester.ensureVisible(suggestion);
    await tester.pumpAndSettle();
    await tester.tap(suggestion);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('selected-medicine-card')), findsOneWidget);
    expect(find.text('테스트정 500mg'), findsOneWidget);
    expect(catalogRepository.searchCount, 1);
  });

  testWidgets(
    'prescription review directly starts inquiry and reaches responses',
    (tester) async {
      await tester.pumpWidget(_testApp(signedIn: true));

      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('prescription-search-button')));
      await tester.pumpAndSettle();

      expect(find.text('타이레놀정 500mg'), findsOneWidget);
      expect(find.textContaining('OCR 연결 전'), findsOneWidget);

      await tester.tap(find.byKey(const Key('confirm-prescription-button')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('medicine-catalog-TEST-T')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('start-inquiry-button')));
      await tester.pumpAndSettle();
      await _advanceInquirySetup(tester);

      expect(find.text('3곳이 응답했어요'), findsOneWidget);
      expect(find.text('한길약국'), findsOneWidget);
      expect(find.text('늘봄온누리약국'), findsOneWidget);
      expect(find.textContaining('가까운 순서'), findsOneWidget);
    },
  );

  testWidgets(
    'double-tapping the confirm button does not open two inquiry screens',
    (tester) async {
      // 약관 확인처럼 실제로는 프레임 여러 개에 걸쳐 끝나는 비동기 작업을
      // 흉내 내야, 두 번째 탭이 첫 번째 탭의 응답 대기 중에 끼어드는
      // 경쟁 상태를 재현할 수 있다.
      await tester.pumpWidget(
        _testApp(
          signedIn: true,
          agreementRepository: FakeAgreementRepository(
            accepted: true,
            checkDelay: const Duration(milliseconds: 300),
          ),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('prescription-search-button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('confirm-prescription-button')));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('medicine-catalog-TEST-T')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('start-inquiry-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('inquiry-radius-stage')), findsOneWidget);
      expect(find.byKey(const Key('confirm-inquiry-medicine-button')), findsNothing);
      final sendButton = find.byKey(const Key('send-inquiry-button'));
      await tester.ensureVisible(sendButton);
      await tester.tap(sendButton);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(sendButton, warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(InquiryScreen), findsOneWidget);
    },
  );

  testWidgets('prescription review allows editing medicine name', (tester) async {
    await tester.pumpWidget(_testApp(signedIn: true));

    await tester.pumpAndSettle();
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
    expect(find.byKey(const Key('prescription-search-button')), findsNothing);

    for (var frame = 0; frame < 14; frame += 1) {
      await tester.pump(const Duration(milliseconds: 100));
      final splashCount = find.byKey(const Key('yakri-splash')).evaluate().length;
      final homeCount = find.byKey(const Key('prescription-search-button')).evaluate().length;
      expect(splashCount + homeCount, 1);
    }

    expect(find.byKey(const Key('yakri-splash')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const Key('yakri-splash')), findsNothing);
    expect(find.byKey(const Key('prescription-search-button')), findsOneWidget);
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

  testWidgets('first launch onboarding leads to authentication before home', (
    tester,
  ) async {
    final onboardingRepository = FakeOnboardingRepository(completed: false);
    final authRepository = FakeAuthRepository();
    addTearDown(authRepository.dispose);

    await tester.pumpWidget(
      YakriApp(
        authRepository: authRepository,
        agreementRepository: FakeAgreementRepository(),
        medicineCatalogRepository: FakeMedicineCatalogRepository(),
        onboardingRepository: onboardingRepository,
        showSplash: false,
        showOnboarding: true,
      ),
    );

    expect(find.byKey(const Key('yakri-onboarding')), findsOneWidget);
    expect(find.byKey(const Key('prescription-search-button')), findsNothing);

    await tester.tap(find.byKey(const Key('onboarding-next-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding-next-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding-next-button')));
    await tester.pumpAndSettle();

    expect(onboardingRepository.completed, isFalse);
    expect(find.byKey(const Key('onboarding-consent-screen')), findsOneWidget);
    for (final key in [
      'onboarding-consent-terms',
      'onboarding-consent-privacy',
      'onboarding-consent-submit',
    ]) {
      final finder = find.byKey(Key(key));
      await tester.scrollUntilVisible(finder, 100, scrollable: find.byType(Scrollable).last);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }
    expect(onboardingRepository.completed, isTrue);
    expect(find.byKey(const Key('auth-welcome')), findsOneWidget);
    expect(find.byKey(const Key('prescription-search-button')), findsNothing);
  });

  testWidgets('signed-out patient cannot open home or bypass authentication', (
    tester,
  ) async {
    await tester.pumpWidget(_testApp(signedIn: false));

    expect(find.byKey(const Key('auth-welcome')), findsOneWidget);
    expect(find.byKey(const Key('direct-search-button')), findsNothing);
    expect(find.text('지금은 둘러보기'), findsNothing);
  });

  testWidgets('logging out closes account routes and returns to authentication', (tester) async {
    final authRepository = FakeAuthRepository(signedIn: true);
    addTearDown(authRepository.dispose);
    await tester.pumpWidget(_testApp(authRepository: authRepository));

    await tester.tap(find.byKey(const Key('home-settings-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-account-entry')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -220));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account-auth-action')));
    await tester.pumpAndSettle();

    expect(authRepository.currentUser, isNull);
    expect(find.byKey(const Key('auth-welcome')), findsOneWidget);
    expect(find.byKey(const Key('direct-search-button')), findsNothing);
  });

  testWidgets('sign-up form replaces login and returns to it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_testApp(signedIn: false));
    await tester.tap(find.byKey(const Key('welcome-login-button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('auth-form')), findsOneWidget);
    expect(find.byKey(const Key('sign-up-extra-fields')), findsNothing);
    await tester.tap(find.text('회원가입'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('auth-password-confirmation-field')), findsOneWidget);
    expect(find.byKey(const Key('sign-up-extra-fields')), findsOneWidget);
    await tester.tap(find.byTooltip('로그인으로 돌아가기'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth-form')), findsOneWidget);
    expect(find.byKey(const Key('sign-up-extra-fields')), findsNothing);
  });

  testWidgets('authentication supports 320px width with 2x text scaling', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final authRepository = FakeAuthRepository();
    addTearDown(authRepository.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: AuthScreen(
            repository: authRepository,
            agreementRepository: FakeAgreementRepository(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('YakRi'), findsOneWidget);
    await tester.drag(find.byKey(const Key('auth-scroll')), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth-email-field')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.byKey(const Key('auth-mode-link')));
    await tester.tap(find.byKey(const Key('auth-mode-link')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('sign-up-extra-fields')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sign-up-extra-fields')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('successful login opens home from the required auth screen', (tester) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(_testApp(signedIn: false));
    expect(find.byKey(const Key('direct-search-button')), findsNothing);
    await tester.tap(find.byKey(const Key('welcome-login-button')));
    await tester.pumpAndSettle();
    haptics.clear();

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
    expect(find.byKey(const Key('auth-screen')), findsNothing);
    expect(find.byKey(const Key('direct-search-button')), findsOneWidget);
    expect(haptics, ['HapticFeedbackType.selectionClick']);
  });

  testWidgets('quick dock gives one selection haptic when opening a destination', (tester) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(_testApp());

    await tester.tap(find.byKey(const Key('home-nearby-tab')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('allow-inquiry-location-button')), findsOneWidget);
    expect(haptics, ['HapticFeedbackType.selectionClick']);
  });

  testWidgets('saved nickname appears on home after leaving account', (tester) async {
    final auth = FakeAuthRepository(signedIn: true)..displayName = '다울';
    addTearDown(auth.dispose);
    await tester.pumpWidget(_testApp(authRepository: auth));
    await tester.pumpAndSettle();
    expect(find.text('다울님, 안녕하세요'), findsOneWidget);

    await tester.tap(find.byKey(const Key('account-button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '닉네임'), '새닉네임');
    await tester.ensureVisible(find.text('닉네임 저장'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('닉네임 저장'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();

    expect(find.text('새닉네임님, 안녕하세요'), findsOneWidget);
  });

  testWidgets('successful login animates the home entrance', (tester) async {
    await tester.pumpWidget(_testApp(signedIn: false));
    await tester.tap(find.byKey(const Key('welcome-login-button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('auth-email-field')), 'daoul@example.com');
    await tester.enterText(find.byKey(const Key('auth-password-field')), 'safe-password');
    await tester.tap(find.byKey(const Key('auth-submit-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(
      tester.widget<FadeTransition>(find.byKey(const Key('launch-home-fade'))).opacity.value,
      0,
    );
    await tester.pump(const Duration(milliseconds: 130));

    final fade = tester.widget<FadeTransition>(find.byKey(const Key('launch-home-fade')));
    expect(fade.opacity.value, greaterThan(0));
    expect(fade.opacity.value, lessThan(1));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('direct-search-button')), findsOneWidget);
  });

  testWidgets('sign-up stores required agreements before opening home', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final agreementRepository = FakeAgreementRepository(accepted: false);
    await tester.pumpWidget(
      _testApp(signedIn: false, agreementRepository: agreementRepository),
    );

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
    expect(find.byKey(const Key('auth-screen')), findsNothing);
    expect(find.byKey(const Key('direct-search-button')), findsOneWidget);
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

    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('direct-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('medicine-name-field')),
      '타이레놀정 500mg',
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('medicine-catalog-TEST-T')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start-inquiry-button')));
    await tester.pumpAndSettle();
    await _advanceInquirySetup(tester);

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
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(agreementRepository.accepted, isTrue);
    expect(agreementRepository.acceptanceCount, 1);
    expect(find.text('3곳이 응답했어요'), findsOneWidget);
  });

  testWidgets('email confirmation opens home after sign-up', (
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
    expect(find.byKey(const Key('direct-search-button')), findsOneWidget);
  });
}

Future<void> _advanceInquirySetup(WidgetTester tester) async {
  expect(find.byKey(const Key('inquiry-radius-stage')), findsOneWidget);
  expect(find.byKey(const Key('confirm-inquiry-medicine-button')), findsNothing);
  expect(find.text('위치 사용 안내'), findsNothing);
  final setup = tester.widget<InquirySetupScreen>(find.byType(InquirySetupScreen));
  expect(setup.medicineItems!.every((item) => item.productCode?.isNotEmpty == true), isTrue);
  await tester.pumpAndSettle();

  final sendButton = find.byKey(const Key('send-inquiry-button'));
  expect(sendButton, findsOneWidget);
  await tester.ensureVisible(sendButton);
  await tester.tap(sendButton);
  await tester.pumpAndSettle();
  if (find.byType(InquiryScreen).evaluate().isNotEmpty) {
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }
}

YakriApp _testApp({
  bool signedIn = true,
  bool showSplash = false,
  FakeAuthRepository? authRepository,
  FakeAgreementRepository? agreementRepository,
  FakeMedicineCatalogRepository? medicineCatalogRepository,
}) {
  return YakriApp(
    authRepository: authRepository ?? FakeAuthRepository(signedIn: signedIn),
    agreementRepository: agreementRepository ?? FakeAgreementRepository(),
    medicineCatalogRepository:
        medicineCatalogRepository ??
        FakeMedicineCatalogRepository(
          results: [
            MedicineCatalogItem(
              productCode: 'TEST-T',
              displayName: '타이레놀정 500mg',
              category: 'non_prescription',
              mappingConfidence: 'unverified',
              dataSource: 'test',
              dataSourceVersion: 'test',
              syncedAt: _catalogSyncedAt,
            ),
          ],
        ),
    onboardingRepository: FakeOnboardingRepository(),
    showSplash: showSplash,
    showOnboarding: false,
  );
}

final _catalogSyncedAt = DateTime.utc(2026, 9, 18);
