import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_expandable_panel.dart';

void main() {
  testWidgets('expansion moves following content monotonically on one timeline', (tester) async {
    Widget page(bool expanded) => MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            YakriExpandablePanel(
              expanded: expanded,
              child: const SizedBox(height: 160, child: Text('선택 항목')),
            ),
            const Text('다음 내용'),
          ],
        ),
      ),
    );
    await tester.pumpWidget(page(false));
    expect(find.text('선택 항목'), findsNothing);
    final start = tester.getTopLeft(find.text('다음 내용')).dy;
    await tester.pumpWidget(page(true));
    var previous = start;
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 64));
      final position = tester.getTopLeft(find.text('다음 내용')).dy;
      expect(position, greaterThanOrEqualTo(previous));
      previous = position;
    }
    expect(previous - start, closeTo(160, .1));
    await tester.pumpWidget(page(false));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('다음 내용')).dy, start);
    expect(find.text('선택 항목'), findsNothing);
  });
}
