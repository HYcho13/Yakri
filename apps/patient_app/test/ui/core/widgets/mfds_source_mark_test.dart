import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/widgets/mfds_source_mark.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('source mark has no white box in ${dark ? 'dark' : 'light'} mode', (tester) async {
      final palette = dark ? YakriPalette.dark : YakriPalette.light;
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? YakriTheme.dark : YakriTheme.light,
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: key,
                child: ColoredBox(
                  color: palette.surface,
                  child: const Padding(padding: EdgeInsets.all(12), child: MfdsSourceMark()),
                ),
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
        if (tester.widget<RawImage>(find.byType(RawImage)).image != null) break;
      }
      expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
      await tester.pumpAndSettle();
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final pixels = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
        final background = [
          palette.surface.r,
          palette.surface.g,
          palette.surface.b,
        ].map((v) => (v * 255).round()).toList();
        // A point within the GIF's original white margin must match the panel.
        final offset = (14 * image.width + 14) * 4;
        for (var channel = 0; channel < 3; channel++) {
          expect(pixels.getUint8(offset + channel), closeTo(background[channel], 1));
        }
        var inkPixels = 0;
        for (var i = 0; i < pixels.lengthInBytes; i += 4) {
          if ((pixels.getUint8(i) - background[0]).abs() > 20) inkPixels++;
        }
        expect(inkPixels, greaterThan(100));
        image.dispose();
      });
    });
  }
}
