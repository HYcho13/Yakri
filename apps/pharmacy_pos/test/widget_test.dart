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
}
