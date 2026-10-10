import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/search/widgets/medicine_catalog_name.dart';

void main() {
  test('Name grouping preserves release formulation, ingredient and all strength text', () {
    final parts = MedicineNameParts.from('타이레놀8시간이알서방정(아세트아미노펜)_(0.65g/1정)');
    expect(parts.primary, '타이레놀8시간이알서방정');
    expect(parts.details, '(아세트아미노펜)_(0.65g/1정)');
    final plain = MedicineNameParts.from('타이레놀정 500mg');
    expect(plain.primary, '타이레놀정 500mg');
    expect(plain.details, isEmpty);
  });
  for (final dark in [false, true]) {
    testWidgets('Long registered name fits 320px doubled text dark=$dark', (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? YakriTheme.dark : YakriTheme.light,
          home: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(20),
                child: MedicineCatalogName(registeredName: '타이레놀8시간이알서방정(아세트아미노펜)_(0.65g/1정)'),
              ),
            ),
          ),
        ),
      );
      expect(find.text('타이레놀8시간이알서방정'), findsOneWidget);
      expect(find.text('(아세트아미노펜)\n(0.65g/1정)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
