// flutter test tool/export_app_icon.dart
// Renders the completed production capsule without the splash wordmark.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_splash_style.dart';
import 'package:yakri_patient/ui/features/splash/widgets/yakri_splash_stage.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('export ${dark ? 'dark' : 'light'} launcher icon from production capsule', (
      tester,
    ) async {
      await tester.runAsync(() async {
        const size = Size.square(1024);
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.drawRect(
          Offset.zero & size,
          Paint()..color = (dark ? YakriPalette.dark : YakriPalette.light).canvas,
        );
        YakriCapsulePainter(
          progress: .78,
          dark: dark,
          ribbonWidth: YakriSplashStyle.refinedRibbonWidth,
        ).paint(canvas, size);
        final picture = recorder.endRecording();
        final image = await picture.toImage(1024, 1024);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('assets/images/app_icon_${dark ? 'dark' : 'light'}.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
        picture.dispose();
      });
    });
  }
}
