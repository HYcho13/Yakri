import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';

import '../../../../support/fakes.dart';

void main() {
  testWidgets(
    'medicine search screen handles a long medicine name at 320px width and 2x text scale',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: YakriTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: MedicineSearchScreen(
              repository: const MockPharmacyRepository(),
              authRepository: FakeAuthRepository(),
              agreementRepository: FakeAgreementRepository(),
              medicineCatalogRepository: FakeMedicineCatalogRepository(),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('medicine-name-field')),
        80,
        scrollable: scrollable,
      );
      await tester.enterText(
        find.byKey(const Key('medicine-name-field')),
        '아주아주아주아주아주아주아주아주긴약품이름테스트정500밀리그램캡슐',
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.byKey(const Key('start-inquiry-button')),
        80,
        scrollable: scrollable,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('start-inquiry-button')), findsOneWidget);
    },
  );
}
