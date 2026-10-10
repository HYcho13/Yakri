import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';

Future<void> open(WidgetTester tester, Widget body, {bool reduced = false}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: YakriTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                YakriRoute<void>(
                  builder: (_) => Scaffold(body: body),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('rightward swipe from screen center goes back', (tester) async {
    await open(tester, const Center(child: Text('destination')));
    await tester.dragFrom(const Offset(300, 300), const Offset(260, 0));
    await tester.pumpAndSettle();
    expect(find.text('destination'), findsNothing);
    expect(find.text('open'), findsOneWidget);
  });
  testWidgets('short, leftward and vertical drags do not go back', (tester) async {
    await open(tester, const Center(child: Text('destination')));
    for (final offset in [const Offset(20, 0), const Offset(-220, 0), const Offset(0, 220)]) {
      await tester.dragFrom(const Offset(300, 300), offset);
      await tester.pumpAndSettle();
      expect(find.text('destination'), findsOneWidget);
    }
  });
  testWidgets('horizontal child scroll wins over back gesture', (tester) async {
    await open(
      tester,
      Center(
        child: SizedBox(
          height: 100,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: List.generate(12, (i) => SizedBox(width: 180, child: Text('chip $i'))),
          ),
        ),
      ),
    );
    await tester.dragFrom(const Offset(300, 300), const Offset(240, 0));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsNothing);
    expect(find.text('chip 0'), findsOneWidget);
  });
  testWidgets('PopScope refusal is respected', (tester) async {
    await open(tester, const PopScope(canPop: false, child: Center(child: Text('protected'))));
    await tester.dragFrom(const Offset(300, 300), const Offset(260, 0));
    await tester.pumpAndSettle();
    expect(find.text('protected'), findsOneWidget);
  });
  testWidgets('gesture also works with reduced motion', (tester) async {
    await open(tester, const Center(child: Text('destination')), reduced: true);
    await tester.dragFrom(const Offset(300, 300), const Offset(260, 0));
    await tester.pumpAndSettle();
    expect(find.text('destination'), findsNothing);
  });
}
