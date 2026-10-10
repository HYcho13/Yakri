import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_home_reveal.dart';

void main() {
  testWidgets('home reveal delays, finishes and does not replay on text updates', (tester) async {
    Widget screen(String text) => MaterialApp(
      home: YakriHomeReveal(delay: const Duration(milliseconds: 55), child: Text(text)),
    );
    await tester.pumpWidget(screen('처음'));
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0);
    await tester.pump(const Duration(milliseconds: 55));
    await tester.pump(const Duration(milliseconds: 260));
    final opacity = tester.widget<Opacity>(find.byType(Opacity)).opacity;
    expect(opacity, greaterThan(0));
    expect(opacity, lessThan(1));
    await tester.pumpAndSettle();
    await tester.pumpWidget(screen('닉네임 갱신'));
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1);
  });
  testWidgets('reduced motion shows content immediately without transform', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: YakriHomeReveal(child: Text('즉시 표시')),
        ),
      ),
    );
    expect(find.text('즉시 표시'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(YakriHomeReveal), matching: find.byType(Transform)),
      findsNothing,
    );
    await tester.pumpAndSettle();
  });
}
