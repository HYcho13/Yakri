import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:yakri_patient/app/yakri_app.dart';

import '../test/support/fakes.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('signed-in patient reaches distance-ordered pharmacy responses', (
    tester,
  ) async {
    await tester.pumpWidget(
      YakriApp(
        authRepository: FakeAuthRepository(signedIn: true),
        agreementRepository: FakeAgreementRepository(),
        medicineCatalogRepository: FakeMedicineCatalogRepository(),
        onboardingRepository: FakeOnboardingRepository(),
        showSplash: false,
        showOnboarding: false,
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
    await tester.tap(find.byKey(const Key('confirm-inquiry-medicine-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('allow-inquiry-location-button')));
    await tester.pumpAndSettle();
    final sendButton = find.byKey(const Key('send-inquiry-button'));
    await tester.ensureVisible(sendButton);
    await tester.tap(sendButton);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('3곳이 응답했어요'), findsOneWidget);
    expect(find.text('한길약국'), findsOneWidget);
    expect(find.textContaining('가까운 순서'), findsOneWidget);
  });
}
