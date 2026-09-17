import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/app/yakri_app.dart';

void main() {
  testWidgets('Yakri home exposes the primary search actions', (tester) async {
    await tester.pumpWidget(const YakriApp());

    expect(find.text('처방전 촬영하기'), findsOneWidget);
    expect(find.text('약품명 직접 검색'), findsOneWidget);
    expect(find.textContaining('최종 조제'), findsOneWidget);
  });

  testWidgets('direct medicine search reaches distance-ordered responses', (
    tester,
  ) async {
    await tester.pumpWidget(const YakriApp());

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
  });

  testWidgets('prescription review requires user confirmation', (tester) async {
    await tester.pumpWidget(const YakriApp());

    await tester.tap(find.byKey(const Key('prescription-search-button')));
    await tester.pumpAndSettle();

    expect(find.text('타이레놀정 500mg'), findsOneWidget);
    expect(find.textContaining('OCR 연결 전'), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirm-prescription-button')));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '타이레놀정 500mg'), findsOneWidget);
  });
}
