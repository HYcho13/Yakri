// flutter test tool/export_splash_frames.dart --dart-define=SPLASH_FRAMES=/absolute/temp/path
// Exports the actual production widget, not a separately re-created animation.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/theme/yakri_splash_style.dart';
import 'package:yakri_patient/ui/core/theme/yakri_typography.dart';
import 'package:yakri_patient/ui/features/splash/widgets/yakri_splash_stage.dart';

void main() {
  testWidgets('export production splash at 60 fps', (tester) async {
    const directory = String.fromEnvironment('SPLASH_FRAMES');
    const slim = bool.fromEnvironment('SPLASH_SLIM');
    if (directory.isEmpty) throw StateError('Set SPLASH_FRAMES to an output directory.');
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      final loader = FontLoader(YakriTypography.primaryFamily);
      for (final weight in ['Regular', 'SemiBold', 'Bold']) {
        loader.addFont(rootBundle.load('assets/fonts/MaruBuri-$weight.otf'));
      }
      await loader.load();
    });
    for (final dark in [false, true]) {
      final themeName = dark ? 'dark' : 'light';
      final boundaryKey = GlobalKey();
      Widget frame(double p) => MaterialApp(
        themeAnimationDuration: Duration.zero,
        debugShowCheckedModeBanner: false,
        theme: dark ? YakriTheme.dark : YakriTheme.light,
        home: RepaintBoundary(
          key: boundaryKey,
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              padding: EdgeInsets.only(top: 59, bottom: 34),
            ),
            child: YakriSplashStage(
              progress: p,
              ribbonWidth: slim
                  ? YakriSplashStyle.slimRibbonWidth
                  : YakriSplashStyle.refinedRibbonWidth,
            ),
          ),
        ),
      );
      await tester.pumpWidget(frame(.7));
      await tester.runAsync(() async {
        await Directory('$directory/$themeName').create(recursive: true);
      });
      for (var i = 0; i <= 90; i++) {
        await tester.pumpWidget(frame(i / 90));
        await tester.pump();
        final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final rendered = await boundary.toImage(pixelRatio: 2);
          final bytes = await rendered.toByteData(format: ui.ImageByteFormat.png);
          await File('$directory/$themeName/frame-${i.toString().padLeft(3, '0')}.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          rendered.dispose();
        });
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
