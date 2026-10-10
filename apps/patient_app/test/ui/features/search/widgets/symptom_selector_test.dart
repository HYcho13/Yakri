import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/symptom_medicine.dart';
import 'package:yakri_patient/ui/features/search/widgets/symptom_selector.dart';

void main() {
  testWidgets('horizontal categories reveal only their child symptoms and do not search', (
    tester,
  ) async {
    SymptomKeyword? searched;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SymptomSelector(onSelected: (value) => searched = value)),
      ),
    );
    expect(find.text('두통'), findsNothing);
    expect(find.text('기침'), findsNothing);
    await tester.tap(find.text('감기·호흡기'));
    await tester.pumpAndSettle();
    expect(searched, isNull);
    expect(find.text('두통'), findsNothing);
    expect(find.text('기침'), findsOneWidget);
    await tester.tap(find.text('기침'));
    expect(searched, SymptomKeyword.cough);
    expect(tester.takeException(), isNull);
  });
  test('every symptom belongs to one category with an explicit source term', () {
    final grouped = SymptomCategory.values.expand((category) => category.symptoms).toList();
    expect(grouped.toSet().length, 20);
    expect(grouped.length, SymptomKeyword.values.length);
    expect(SymptomKeyword.soreThroat.searchTerm, '인후통');
    expect(SymptomKeyword.bloating.searchTerm, '복부팽만');
  });
}
