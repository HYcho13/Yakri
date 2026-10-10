import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

/// A one-time visual acknowledgement of a persisted inquiry, not pharmacy stock.
class InquiryReceiptHero extends StatefulWidget {
  const InquiryReceiptHero({
    required this.title,
    required this.subtitle,
    this.completed = true,
    super.key,
  });
  final String title;
  final String subtitle;
  final bool completed;
  @override
  State<InquiryReceiptHero> createState() => _InquiryReceiptHeroState();
}

class _InquiryReceiptHeroState extends State<InquiryReceiptHero>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: YakriMotion.homeSection,
  );
  bool _started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      _started = true;
    } else if (!_started) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Semantics(
      liveRegion: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final progress = Curves.easeOutCubic.transform(_controller.value);
          final palette = context.palette;
          return Opacity(
            key: const Key('receipt-hero-opacity'),
            opacity: progress,
            child: Transform.translate(
              offset: Offset(0, YakriMotion.homeSectionOffset * (1 - progress)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  Center(
                    child: ExcludeSemantics(
                      child: Transform.scale(
                        scale: .88 + .12 * progress,
                        child: SizedBox.square(
                          dimension: 88,
                          child: widget.completed
                              ? CustomPaint(
                                  key: const Key('receipt-completion-mark'),
                                  painter: _CompletionPainter(
                                    progress: _controller.value,
                                    color: palette.accent,
                                    fill: palette.mintSoft,
                                  ),
                                )
                              : Icon(
                                  Icons.info_outline_rounded,
                                  size: 64,
                                  color: palette.textSecondary,
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.subtitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: palette.textSecondary),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CompletionPainter extends CustomPainter {
  const _CompletionPainter({required this.progress, required this.color, required this.fill});
  final double progress;
  final Color color;
  final Color fill;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    canvas.drawCircle(center, size.width / 2, Paint()..color = fill);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: size.width * .43),
      -math.pi / 2,
      2 * math.pi * (progress / .65).clamp(0, 1),
      false,
      stroke,
    );
    final check = Path()
      ..moveTo(size.width * .30, size.height * .51)
      ..lineTo(size.width * .44, size.height * .65)
      ..lineTo(size.width * .70, size.height * .37);
    final metric = check.computeMetrics().first;
    stroke.strokeWidth = 5;
    canvas.drawPath(
      metric.extractPath(0, metric.length * ((progress - .25) / .75).clamp(0, 1)),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _CompletionPainter old) =>
      old.progress != progress || old.color != color || old.fill != fill;
}
