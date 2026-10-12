import 'package:yakri_patient/ui/core/theme/yakri_typography.dart';
import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_splash_style.dart';

// The app, interactive previews and exported movie render this same frame.
class YakriSplashStage extends StatelessWidget {
  const YakriSplashStage({
    required this.progress,
    this.reduceMotion = false,
    this.ribbonWidth = YakriSplashStyle.refinedRibbonWidth,
    super.key,
  }) : assert(ribbonWidth > 0 && ribbonWidth <= YakriSplashStyle.originalRibbonWidth);

  final double progress;
  final bool reduceMotion;
  final double ribbonWidth;

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final exit = reduceMotion ? Curves.easeInOut.transform(p) : YakriSplashStyle.exit.transform(p);
    final word = reduceMotion ? 1.0 : YakriSplashStyle.word.transform(p);
    final tagline = reduceMotion ? 1.0 : YakriSplashStyle.tagline.transform(p);
    final settle = reduceMotion ? 1.0 : YakriSplashStyle.draw.transform(p);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: palette.canvas,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ColoredBox(
          key: const Key('splash-background'),
          color: palette.canvas,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Semantics(
                    label: '${context.l10n.appName}, ${context.l10n.splashTagline}',
                    image: true,
                    child: ExcludeSemantics(
                      child: Opacity(
                        key: const Key('splash-brand-opacity'),
                        opacity: 1 - exit,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            RepaintBoundary(
                              child: Transform.rotate(
                                angle: YakriSplashStyle.rotationRadians * (1 - settle),
                                child: Transform.scale(
                                  scale:
                                      YakriSplashStyle.scaleFrom +
                                      (1 - YakriSplashStyle.scaleFrom) * settle,
                                  child: SizedBox.square(
                                    key: const Key('splash-vector-logo'),
                                    dimension: YakriSplashStyle.heroSize,
                                    child: CustomPaint(
                                      painter: YakriCapsulePainter(
                                        progress: reduceMotion ? .78 : p,
                                        dark: dark,
                                        ribbonWidth: ribbonWidth,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Opacity(
                              opacity: word,
                              child: Transform.translate(
                                offset: Offset(0, reduceMotion ? 0 : 10 * (1 - word)),
                                child: Text(
                                  context.l10n.appName,
                                  key: const Key('splash-wordmark'),
                                  style: TextStyle(
                                    fontFamily: YakriTypography.primaryFamily,
                                    color: palette.textPrimary,
                                    fontSize: YakriSplashStyle.wordSize,
                                    fontWeight: FontWeight.w800,
                                    height: 1.08,
                                    letterSpacing: -1.8,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Opacity(
                              opacity: tagline,
                              child: Text(
                                context.l10n.splashTagline,
                                key: const Key('splash-tagline'),
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: YakriSplashStyle.taglineSize,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 1.8,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Shared by the production splash and the launcher icon exporter.
class YakriCapsulePainter extends CustomPainter {
  const YakriCapsulePainter({
    required this.progress,
    required this.dark,
    required this.ribbonWidth,
  });
  final double progress;
  final bool dark;
  final double ribbonWidth;

  // A single geometry from the first hairline to the finished ribbon.
  // Each half has tangent continuity with the other; there is no bitmap swap.
  static final _upper =
      (Path()
            ..moveTo(-85, -65)
            ..lineTo(85, -65)
            ..cubicTo(120.9, -65, 150, -35.9, 150, 0)
            ..cubicTo(150, 35.9, 120.9, 65, 85, 65))
          .computeMetrics()
          .first;
  static final _lower =
      (Path()
            ..moveTo(85, 65)
            ..lineTo(-85, 65)
            ..cubicTo(-120.9, 65, -150, 35.9, -150, 0)
            ..cubicTo(-150, -35.9, -120.9, -65, -85, -65))
          .computeMetrics()
          .first;
  static final _bridge =
      (Path()
            ..moveTo(-85, -65)
            ..cubicTo(16, -65, -16, 65, 85, 65))
          .computeMetrics()
          .first;

  // Sampling the path's normal produces a tapering ribbon, instead of a thick
  // round cap colliding with the destination. The moving tip rounds out only
  // as the two paths meet. 96 samples are bounded independently of screen size.
  Path _ribbon(ui.PathMetric metric, double amount, double width, {bool bridge = false}) {
    final path = Path();
    final left = <Offset>[];
    final right = <Offset>[];
    final length = metric.length * amount;
    final seal = Curves.easeInOut.transform(((amount - .86) / .14).clamp(0.0, 1.0));
    for (var i = 0; i <= 96; i++) {
      final distance = length * i / 96;
      final tangent = metric.getTangentForOffset(distance)!;
      final normal = Offset(-tangent.vector.dy, tangent.vector.dx);
      final remaining = length - distance;
      final taper = Curves.easeOutSine.transform(
        math.min(remaining / 48, distance / 28).clamp(0.0, 1.0),
      );
      final body = bridge ? 1 + .06 * math.sin(math.pi * distance / metric.length) : 1.0;
      final halfWidth = width * .5 * body * (seal + (1 - seal) * taper);
      left.add(tangent.position + normal * halfWidth);
      right.add(tangent.position - normal * halfWidth);
    }
    path.addPolygon([...left, ...right.reversed], true);
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final trace = YakriSplashStyle.draw.transform(progress);
    if (trace <= 0) return;
    final body = YakriSplashStyle.resolve.transform(progress);
    final connect = YakriSplashStyle.bridge.transform(progress);
    final colors = dark ? YakriSplashStyle.darkRibbon : YakriSplashStyle.lightRibbon;
    final width = 1.5 + (ribbonWidth - 1.5) * body;
    final bounds = const Rect.fromLTWH(-172, -92, 344, 184);

    canvas.save();
    canvas.scale(size.width / 400, size.height / 400);
    canvas.translate(200, 200);
    canvas.rotate(-math.pi / 4);

    final ribbons = Path()
      ..addPath(_ribbon(_upper, trace, width), Offset.zero)
      ..addPath(_ribbon(_lower, trace, width), Offset.zero);

    canvas.drawPath(
      ribbons,
      Paint()
        ..shader = LinearGradient(
          colors: colors,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: const [0, .48, 1],
        ).createShader(bounds),
    );

    if (connect > 0) {
      final bridge = _ribbon(_bridge, connect, width, bridge: true);
      // Only the crossing casts a seam shadow, clipped to the existing ribbon.
      canvas.save();
      canvas.clipPath(ribbons);
      canvas.drawPath(
        bridge.shift(const Offset(0, 5)),
        Paint()
          ..color = Colors.black.withValues(alpha: .07 * connect)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.restore();
      canvas.drawPath(
        bridge,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors[0], colors[1], colors[2]],
          ).createShader(bounds),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(YakriCapsulePainter oldDelegate) =>
      progress != oldDelegate.progress ||
      dark != oldDelegate.dark ||
      ribbonWidth != oldDelegate.ribbonWidth;
}
