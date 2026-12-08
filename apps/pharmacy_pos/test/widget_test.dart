import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_pharmacy_pos/main.dart';

void main() {
  testWidgets('demo response requires a selection and stays local', (
    tester,
  ) async {
    await tester.pumpWidget(const YakriPosApp());
    expect(find.text('시연용 · 서버 연결 안 됨'), findsOneWidget);
    var button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '시연 응답 처리'),
    );
    expect(button.onPressed, isNull);
    await tester.tap(find.text('보유 확인'));
    await tester.pumpAndSettle();
    button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '시연 응답 처리'),
    );
    expect(button.onPressed, isNotNull);
    await tester.tap(find.text('시연 응답 처리'));
    await tester.pumpAndSettle();
    expect(find.text('시연 응답 완료'), findsOneWidget);
  });
  testWidgets(
    'the inventory screen updates and displays local stock movements',
    (tester) async {
      await tester.pumpWidget(const YakriPosApp());
      await tester.tap(find.text('재고'));
      await tester.pumpAndSettle();
      final quantity = find.byKey(const Key('demo-stock-quantity'));
      await tester.enterText(quantity, '5');
      await tester.tap(find.widgetWithText(OutlinedButton, '입고 기록'));
      await tester.pumpAndSettle();
      expect(find.text('15개'), findsOneWidget);
      await tester.enterText(quantity, '2');
      await tester.tap(find.widgetWithText(OutlinedButton, '판매 기록'));
      await tester.pumpAndSettle();
      expect(find.text('13개'), findsOneWidget);
      expect(find.text('-2개'), findsOneWidget);
    },
  );
}
