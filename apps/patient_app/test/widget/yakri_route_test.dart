import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';

void main() {
  testWidgets('incoming text stays hidden until web exit phase completes', (tester) async {
    await tester.pumpWidget(const _TransitionHarness(primaryValue: 0.2));
    expect(tester.widget<Opacity>(find.byKey(const Key('yakri-route-opacity'))).opacity, 0);
    await tester.pumpWidget(const _TransitionHarness(primaryValue: 0.4));
    expect(
      tester.widget<Opacity>(find.byKey(const Key('yakri-route-opacity'))).opacity,
      greaterThan(0),
    );
  });

  testWidgets('route blocks taps until transition completes', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              YakriRoute<void>(
                builder: (_) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => taps++,
                      child: const Text('new action'),
                    ),
                  ),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('new action'), warnIfMissed: false);
    expect(taps, 0);
    await tester.pumpAndSettle();
    await tester.tap(find.text('new action'));
    expect(taps, 1);
  });

  testWidgets('route entry matches the web tab fade, rise, and scale', (
    tester,
  ) async {
    await tester.pumpWidget(const _TransitionHarness());

    final translation = tester.widget<Transform>(
      find.byKey(const Key('yakri-route-translation')),
    );
    final scale = tester.widget<Transform>(
      find.byKey(const Key('yakri-route-scale')),
    );
    final opacity = tester.widget<Opacity>(
      find.byKey(const Key('yakri-route-opacity')),
    );

    expect(translation.transform.getTranslation().x, 0);
    expect(translation.transform.getTranslation().y, greaterThan(0));
    expect(scale.transform.entry(0, 0), inExclusiveRange(0.992, 1));
    expect(opacity.opacity, inExclusiveRange(0, 1));
  });

  testWidgets('route exit rises without diagonal movement', (tester) async {
    await tester.pumpWidget(const _TransitionHarness(reverse: true));

    final translation = tester.widget<Transform>(
      find.byKey(const Key('yakri-route-translation')),
    );
    expect(translation.transform.getTranslation().x, 0);
    expect(translation.transform.getTranslation().y, lessThan(0));
  });

  testWidgets('reduced motion removes route translation', (tester) async {
    await tester.pumpWidget(const _TransitionHarness(reduceMotion: true));

    expect(
      find.byKey(const Key('yakri-route-translation')),
      findsNothing,
    );
    expect(find.text('두 번째 화면'), findsOneWidget);
  });

  testWidgets('screen fades out while a new route covers it, instead of staying static', (
    tester,
  ) async {
    // 이 화면 자신의 등장은 이미 끝난(animation=1, 완전히 자리 잡은) 상태를 고정하고
    // secondaryAnimation만 움직여, "위에 새 라우트가 쌓일 때"만 격리해서 검증한다.
    await tester.pumpWidget(
      const _TransitionHarness(settled: true, secondaryAnimationValue: 0),
    );
    final beforeCovered = tester
        .widget<Opacity>(find.byKey(const Key('yakri-route-opacity')))
        .opacity;

    await tester.pumpWidget(
      const _TransitionHarness(settled: true, secondaryAnimationValue: 1),
    );
    final fullyCovered = tester
        .widget<Opacity>(find.byKey(const Key('yakri-route-opacity')))
        .opacity;

    expect(beforeCovered, 1);
    expect(
      fullyCovered,
      lessThan(beforeCovered),
      reason: '새 라우트가 완전히 덮으면 아래 화면은 보이지 않아야 두 화면이 겹쳐 보이지 않음',
    );
  });

  testWidgets('screen fades back in as the covering route is popped', (
    tester,
  ) async {
    await tester.pumpWidget(
      const _TransitionHarness(settled: true, secondaryAnimationValue: 1),
    );
    final stillCovered = tester
        .widget<Opacity>(find.byKey(const Key('yakri-route-opacity')))
        .opacity;

    await tester.pumpWidget(
      const _TransitionHarness(settled: true, secondaryAnimationValue: 0),
    );
    final revealedAgain = tester
        .widget<Opacity>(find.byKey(const Key('yakri-route-opacity')))
        .opacity;

    expect(revealedAgain, greaterThan(stillCovered));
    expect(revealedAgain, 1);
  });
}

class _TransitionHarness extends StatelessWidget {
  const _TransitionHarness({
    this.reduceMotion = false,
    this.reverse = false,
    this.settled = false,
    this.secondaryAnimationValue = 0,
    this.primaryValue = 0.5,
  });

  final bool reduceMotion;
  final bool reverse;
  final double primaryValue;

  /// true면 이 라우트 자신의 등장 애니메이션이 이미 끝난(1.0) 상태로 고정한다.
  final bool settled;
  final double secondaryAnimationValue;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: YakriTheme.light.copyWith(pageTransitionsTheme: const PageTransitionsTheme()),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Builder(
          builder: (context) {
            final route = YakriRoute<void>(builder: (_) => const SizedBox());
            final Animation<double> primary = reverse
                ? const _ReverseAnimation(0.5)
                : AlwaysStoppedAnimation<double>(settled ? 1 : primaryValue);
            return route.transitionsBuilder(
              context,
              primary,
              AlwaysStoppedAnimation<double>(secondaryAnimationValue),
              const Scaffold(body: Center(child: Text('두 번째 화면'))),
            );
          },
        ),
      ),
    );
  }
}

class _ReverseAnimation extends Animation<double> {
  const _ReverseAnimation(this.value);

  @override
  final double value;

  @override
  AnimationStatus get status => AnimationStatus.reverse;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void addStatusListener(AnimationStatusListener listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  void removeStatusListener(AnimationStatusListener listener) {}
}
