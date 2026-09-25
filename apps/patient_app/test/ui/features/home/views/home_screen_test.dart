import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/home/views/home_screen.dart';

import '../../../../support/fakes.dart';

void main() {
  testWidgets('home dashboard leads with search and keeps quick navigation below content', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: HomeScreen(
          authRepository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
        ),
      ),
    );
    await tester.pump();

    final search = find.byKey(const Key('direct-search-button'));
    final scan = find.byKey(const Key('prescription-search-button'));
    final saved = find.byKey(const Key('saved-medicines-button'));
    final settings = find.byKey(const Key('home-settings-button'));
    expect(tester.getTopLeft(search).dy, lessThan(tester.getTopLeft(scan).dy));
    expect(tester.getTopLeft(scan).dy, lessThan(tester.getTopLeft(saved).dy));
    expect(find.ancestor(of: settings, matching: find.byType(ListView)), findsNothing);

    await tester.tap(search);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('medicine-name-field')), findsOneWidget);
  });

  testWidgets(
    'home screen scrolls to every primary action at 320px width and 2x text scale without overflow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: YakriTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: HomeScreen(
              authRepository: FakeAuthRepository(),
              agreementRepository: FakeAgreementRepository(),
              medicineCatalogRepository: FakeMedicineCatalogRepository(),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final scrollable = find.byType(Scrollable);
      for (final key in const [
        Key('prescription-search-button'),
        Key('direct-search-button'),
      ]) {
        await tester.scrollUntilVisible(
          find.byKey(key),
          80,
          scrollable: scrollable,
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(key), findsOneWidget);
      }
    },
  );
}
