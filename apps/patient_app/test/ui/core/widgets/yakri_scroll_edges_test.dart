import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_scroll_edges.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';

void main() {
  testWidgets('scroll edges follow overflow and do not block list taps', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Scaffold(
          body: YakriScrollEdges(
            child: ListView(
              controller: controller,
              children: [
                for (var i = 0; i < 30; i++) ListTile(title: Text('항목 $i'), onTap: () => taps++),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scroll-edge-top')), findsNothing);
    expect(find.byKey(const Key('scroll-edge-bottom')), findsOneWidget);
    await tester.tap(find.text('항목 0'));
    expect(taps, 1);
    controller.jumpTo(200);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scroll-edge-top')), findsOneWidget);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scroll-edge-bottom')), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('static content has no edge overlay', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.dark,
        home: const Scaffold(body: YakriScrollEdges(child: Text('정적 화면'))),
      ),
    );
    expect(find.byKey(const Key('scroll-edge-top')), findsNothing);
    expect(find.byKey(const Key('scroll-edge-bottom')), findsNothing);
  });
}
