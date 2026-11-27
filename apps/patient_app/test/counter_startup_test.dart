import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/counter_showcase/counter_startup.dart';

void main() {
  testWidgets('slow startup keeps the terminal mounted and covered until ready', (tester) async {
    final ready = ValueNotifier(false);
    addTearDown(ready.dispose);
    var taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder(
          valueListenable: ready,
          builder: (_, value, _) => CounterStartup(
            ready: value,
            child: Scaffold(
              body: TextButton(onPressed: () => taps++, child: const Text('문의 열기')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final splash = find.byKey(const Key('yakri-splash'));
    final inquiry = find.text('문의 열기');
    expect(splash, findsOneWidget);
    expect(inquiry, findsOneWidget);
    expect(inquiry.hitTestable(), findsNothing);

    ready.value = true;
    await tester.pump();
    expect(splash, findsOneWidget);
    await tester.pumpAndSettle();
    expect(splash, findsNothing);
    await tester.tap(inquiry);
    expect(taps, 1);
  });
}
