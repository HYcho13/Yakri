import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/onboarding/views/onboarding_screen.dart';

import '../../../../support/fakes.dart';

void main() {
  testWidgets('onboarding renders without overflow at 320px width and 2x text scale', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
          child: OnboardingScreen(
            repository: FakeOnboardingRepository(),
            onCompleted: () {},
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('onboarding-next-button')), findsOneWidget);
  });
}
