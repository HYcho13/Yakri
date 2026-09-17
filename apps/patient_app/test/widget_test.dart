import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/app/yakri_app.dart';

void main() {
  testWidgets('Yakri home exposes the primary search actions', (tester) async {
    await tester.pumpWidget(const YakriApp());

    expect(find.text('처방전 촬영하기'), findsOneWidget);
    expect(find.text('약품명 직접 검색'), findsOneWidget);
    expect(find.textContaining('최종 조제'), findsOneWidget);
  });
}
