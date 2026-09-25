import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/features/feedback/views/response_feedback_screen.dart';

void main() {
  testWidgets('사유 선택 전에는 전송할 수 없고 선택 후 완료 상태를 보여준다', (tester) async {
    ResponseFeedbackReason? submitted;
    await tester.pumpWidget(
      MaterialApp(
        home: ResponseFeedbackScreen(
          pharmacyName: '새봄약국',
          respondedAt: DateTime(2026, 9, 18, 14, 32),
          onSubmit: (reason, _) async => submitted = reason,
        ),
      ),
    );

    final submit = find.byKey(const Key('submit-response-feedback'));
    await tester.scrollUntilVisible(
      submit,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.tap(find.text('재고가 없었어요'));
    await tester.pump();
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(submitted, ResponseFeedbackReason.unavailable);
    expect(find.text('내용을 접수했어요'), findsOneWidget);
  });
}
