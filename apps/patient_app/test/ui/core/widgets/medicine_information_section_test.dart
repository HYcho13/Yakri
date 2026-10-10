import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/widgets/medicine_information_section.dart';

void main() {
  test('adds paragraph spacing without changing medical wording or punctuation', () {
    const source = '다른 약과 함께 복용하지 마십시오. 복용 중에는 음주하지 마십시오.';
    final formatted = formatMedicineInformation(source);
    expect(formatted, contains('마십시오.\n\n복용'));
    expect(formatted.replaceAll(RegExp(r'\s'), ''), source.replaceAll(RegExp(r'\s'), ''));
  });
  test('keeps parenthetical lists, decimals and final conditional instruction intact', () {
    final source =
        '${List.filled(8, '발진, 가려움, 어지러움').join(', ')}, '
        '드물게 (구역, 구토, 부종), 0.5mg 복용 중 이상이 나타나는 경우 복용을 즉각 중지하고 의사 또는 약사와 상의하십시오.';
    final formatted = formatMedicineInformation(source);
    expect(formatted, contains('\n'));
    expect(formatted, contains('(구역, 구토, 부종)'));
    expect(formatted, contains('0.5mg'));
    expect(formatted, contains('나타나는 경우 복용을 즉각 중지하고 의사 또는 약사와 상의하십시오.'));
    expect(formatted.replaceAll(RegExp(r'\s'), ''), source.replaceAll(RegExp(r'\s'), ''));
  });
  testWidgets('information remains readable at 320px with large text and dark mode', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: MedicineInformationSection(
                title: '상호작용',
                text: '다른 해열진통제와 함께 복용하지 마십시오. 복용 중에는 음주하지 마십시오.',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('상호작용'), findsOneWidget);
    expect(tester.widget<SelectableText>(find.byType(SelectableText)).data, contains('음주하지 마십시오.'));
    expect(tester.takeException(), isNull);
  });
}
