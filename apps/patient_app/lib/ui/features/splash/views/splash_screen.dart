import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    required this.onFinished,
    super.key,
    this.duration = YakriMotion.brandHero,
  });

  final VoidCallback onFinished;
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onFinished();
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    _controller.duration = reduceMotion ? YakriMotion.reducedMotion : widget.duration;
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        key: const Key('yakri-splash'),
        body: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final exit = _interval(0.82, 1, Curves.easeInOutCubic);
            final background = Color.lerp(
              YakriColors.inkNavy,
              context.palette.canvas,
              exit,
            )!;

            return ColoredBox(
              color: background,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _AmbientGlow(progress: 1 - exit),
                  SafeArea(
                    child: Center(
                      child: Transform.translate(
                        offset: Offset(0, -20 * exit),
                        child: Opacity(
                          opacity: 1 - _interval(0.88, 1, Curves.easeIn),
                          child: _BrandReveal(progress: _controller.value),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  double _interval(double begin, double end, Curve curve) {
    return curve.transform(
      ((_controller.value - begin) / (end - begin)).clamp(0.0, 1.0),
    );
  }
}

class _BrandReveal extends StatelessWidget {
  const _BrandReveal({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final pathProgress = CurvedAnimation(
      parent: AlwaysStoppedAnimation(progress),
      curve: const Interval(0.04, 0.56, curve: Curves.easeOutCubic),
    ).value;
    final wordProgress = CurvedAnimation(
      parent: AlwaysStoppedAnimation(progress),
      curve: const Interval(0.46, 0.76, curve: Curves.easeOutCubic),
    ).value;
    final taglineProgress = CurvedAnimation(
      parent: AlwaysStoppedAnimation(progress),
      curve: const Interval(0.62, 0.82, curve: Curves.easeOut),
    ).value;

    return LayoutBuilder(
      builder: (context, constraints) {
        final logoSize = (constraints.maxWidth * 0.46).clamp(164.0, 230.0);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              image: true,
              label: 'YakRi 캡슐 도로 로고',
              child: SizedBox.square(
                dimension: logoSize,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipPath(
                      clipper: _DiagonalRevealClipper(pathProgress),
                      child: Transform.scale(
                        scale: 0.92 + (0.08 * pathProgress),
                        child: Image.asset(
                          'assets/images/yakri-brandmark.png',
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                    ),
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _RoadSparkPainter(pathProgress),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Opacity(
              opacity: wordProgress,
              child: Transform.translate(
                offset: Offset(0, 12 * (1 - wordProgress)),
                child: const Text(
                  'YakRi',
                  key: Key('splash-wordmark'),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 13),
            Opacity(
              opacity: taglineProgress,
              child: const Text(
                '약을 찾는 길을 잇다',
                style: TextStyle(
                  color: Color(0xFFC7D6E7),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.4,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DiagonalRevealClipper extends CustomClipper<Path> {
  const _DiagonalRevealClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final sweep = (size.width * 1.8 * progress) - (size.width * 0.4);
    return Path()
      ..moveTo(0, size.height)
      ..lineTo(sweep, size.height)
      ..lineTo(sweep + size.width * 0.62, 0)
      ..lineTo(0, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant _DiagonalRevealClipper oldClipper) {
    return oldClipper.progress != progress;
  }
}

class _RoadSparkPainter extends CustomPainter {
  const _RoadSparkPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 0.98) return;
    final offset = Offset(
      size.width * (0.18 + (0.66 * progress)),
      size.height * (0.82 - (0.64 * progress)),
    );
    final glow = Paint()
      ..color = YakriColors.cyan.withValues(alpha: 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    final core = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    canvas.drawCircle(offset, 18, glow);
    canvas.drawCircle(offset, 3.2, core);
  }

  @override
  bool shouldRepaint(covariant _RoadSparkPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: progress,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.2, -0.1),
            radius: 0.78,
            colors: [
              YakriColors.teal.withValues(alpha: 0.2),
              YakriColors.inkNavy.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
