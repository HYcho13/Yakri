import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/splash/views/splash_screen.dart';
import 'package:yakri_patient/ui/features/splash/widgets/yakri_splash_stage.dart';

void main() {
  Widget wrap(Widget child, {bool dark = false, bool reduce = false, double textScale = 1}) =>
      MaterialApp(
        themeAnimationDuration: Duration.zero,
        theme: dark ? YakriTheme.dark : YakriTheme.light,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce, textScaler: TextScaler.linear(textScale)),
          child: child,
        ),
      );

  Future<ByteData> logoPixels(
    WidgetTester tester,
    double p, {
    bool dark = true,
    bool reduce = false,
  }) async {
    await tester.pumpWidget(
      wrap(
        YakriSplashStage(progress: p, reduceMotion: reduce),
        dark: dark,
      ),
    );
    final paint = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byKey(const Key('splash-vector-logo')),
        matching: find.byType(CustomPaint),
      ),
    );
    final recorder = ui.PictureRecorder();
    paint.painter!.paint(Canvas(recorder), const Size(400, 400));
    final picture = recorder.endRecording();
    final bytes = await tester.runAsync(() async {
      final image = await picture.toImage(400, 400);
      final result = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
      image.dispose();
      return result;
    });
    picture.dispose();
    return bytes!;
  }

  // 64×64 심볼 좌표를 400px 캔버스 픽셀로 바꿔 알파 값을 읽는다.
  int alphaAt(ByteData bytes, double x, double y) {
    final px = (x * 400 / 64).round();
    final py = (y * 400 / 64).round();
    return bytes.getUint8((py * 400 + px) * 4 + 3);
  }

  // 캡슐 구멍 안쪽(이음선 양옆)과 핀 몸통(캡슐 아래) 좌표.
  final capsuleInterior = [
    (32 + 6 / math.sqrt2, 25 - 6 / math.sqrt2),
    (32 - 6 / math.sqrt2, 25 + 6 / math.sqrt2),
  ];
  const pinBody = (32.0, 44.0);

  testWidgets('capsule opens inside the pin and stays open once settled in both themes', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      final closed = await logoPixels(tester, .1, dark: dark);
      for (final (x, y) in capsuleInterior) {
        expect(alphaAt(closed, x, y), 255, reason: 'capsule hole is closed before it opens');
      }
      for (final progress in [.5, .78]) {
        final bytes = await logoPixels(tester, progress, dark: dark);
        for (final (x, y) in capsuleInterior) {
          expect(alphaAt(bytes, x, y), 0);
        }
        expect(alphaAt(bytes, pinBody.$1, pinBody.$2), 255);
      }
      final reduced = await logoPixels(tester, .05, dark: dark, reduce: true);
      for (final (x, y) in capsuleInterior) {
        expect(alphaAt(reduced, x, y), 0);
      }
    }
  });

  testWidgets('reduced motion keeps identical settled geometry', (tester) async {
    final early = await logoPixels(tester, .2, reduce: true);
    final later = await logoPixels(tester, .6, reduce: true);
    expect(early.buffer.asUint8List(), later.buffer.asUint8List());
  });

  testWidgets('completion fires once and rebuilding never replays', (tester) async {
    var count = 0;
    final splash = SplashScreen(onFinished: () => count++);
    await tester.pumpWidget(wrap(splash));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pumpWidget(wrap(splash, dark: true));
    await tester.pump(const Duration(milliseconds: 749));
    expect(count, 0);
    await tester.pump(const Duration(milliseconds: 17));
    expect(count, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(count, 1);
  });

  testWidgets('disposing before completion cancels callback', (tester) async {
    var count = 0;
    await tester.pumpWidget(wrap(SplashScreen(onFinished: () => count++)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    expect(count, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every phase renders in both themes and the wordmark settles in place', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      await tester.pumpWidget(wrap(const YakriSplashStage(progress: .8), dark: dark));
      final settled = tester.getRect(find.byKey(const Key('splash-wordmark')));
      for (final p in [.0, .2, .4, .7, 1.0]) {
        await tester.pumpWidget(wrap(YakriSplashStage(progress: p), dark: dark));
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(wrap(const YakriSplashStage(progress: .75), dark: dark));
      expect(tester.getRect(find.byKey(const Key('splash-wordmark'))), settled);
    }
  });

  for (final dark in [false, true]) {
    testWidgets('native first frame and final canvas match, dark=$dark', (tester) async {
      await tester.pumpWidget(wrap(const YakriSplashStage(progress: 0), dark: dark));
      expect(
        tester.widget<ColoredBox>(find.byKey(const Key('splash-background'))).color,
        dark ? YakriPalette.dark.canvas : YakriPalette.light.canvas,
      );
      await tester.pumpWidget(wrap(const YakriSplashStage(progress: 1), dark: dark));
      expect(
        tester.widget<ColoredBox>(find.byKey(const Key('splash-background'))).color,
        dark ? YakriPalette.dark.canvas : YakriPalette.light.canvas,
      );
      final overlay = tester
          .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>).last,
          )
          .value;
      expect(overlay.statusBarIconBrightness, dark ? Brightness.light : Brightness.dark);
      expect(tester.widget<Opacity>(find.byKey(const Key('splash-brand-opacity'))).opacity, 0);
    });
  }

  testWidgets('small landscape and large text fit every phase', (tester) async {
    tester.view.physicalSize = const Size(568, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final progress in [0.0, .2, .4, .6, .8, 1.0]) {
      await tester.pumpWidget(wrap(YakriSplashStage(progress: progress), textScale: 2));
      expect(tester.takeException(), isNull);
      final rect = tester.getRect(find.byKey(const Key('splash-vector-logo')));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(568));
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(320));
    }
  });

  testWidgets('reduced motion shows settled brand and finishes by the next frame', (tester) async {
    var count = 0;
    await tester.pumpWidget(wrap(SplashScreen(onFinished: () => count++), reduce: true));
    final stage = tester.widget<YakriSplashStage>(find.byType(YakriSplashStage));
    expect(stage.reduceMotion, isTrue);
    expect(tester.widget<Opacity>(find.byKey(const Key('splash-brand-opacity'))).opacity, 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 296));
    expect(count, 1);
  });

  testWidgets('light and dark remain distinct throughout and never swap in a bitmap', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      final palette = dark ? YakriPalette.dark : YakriPalette.light;
      for (final p in [.01, .15, .3, .45, .6, .75, .95]) {
        await tester.pumpWidget(wrap(YakriSplashStage(progress: p), dark: dark));
        expect(
          tester.widget<ColoredBox>(find.byKey(const Key('splash-background'))).color,
          palette.canvas,
        );
        expect(
          tester.widget<Text>(find.byKey(const Key('splash-wordmark'))).style!.color,
          palette.textPrimary,
        );
        expect(
          tester.widget<Text>(find.byKey(const Key('splash-tagline'))).style!.color,
          palette.textSecondary,
        );
        expect(find.byType(Image), findsNothing);
        expect(find.byKey(const Key('splash-vector-logo')), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
  });
}
