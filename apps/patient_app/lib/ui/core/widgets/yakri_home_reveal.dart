import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';

/// Matches global.css revealSection/panelReveal, once per mounted home.
class YakriHomeReveal extends StatefulWidget {
  const YakriHomeReveal({
    required this.child,
    this.delay = Duration.zero,
    this.section = false,
    super.key,
  });
  final Widget child;
  final Duration delay;
  final bool section;
  @override
  State<YakriHomeReveal> createState() => _YakriHomeRevealState();
}

class _YakriHomeRevealState extends State<YakriHomeReveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.delay + (widget.section ? YakriMotion.homeSection : YakriMotion.homePanel),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final total = _controller.duration!.inMicroseconds;
        final delay = widget.delay.inMicroseconds / total;
        final progress = const Cubic(
          .16,
          1,
          .3,
          1,
        ).transform(((_controller.value - delay) / (1 - delay)).clamp(0, 1));
        return ExcludeSemantics(
          excluding: progress == 0,
          child: IgnorePointer(
            ignoring: progress == 0,
            child: Opacity(
              opacity: progress,
              child: Transform.translate(
                offset: Offset(
                  0,
                  (widget.section ? YakriMotion.homeSectionOffset : YakriMotion.homePanelOffset) *
                      (1 - progress),
                ),
                child: Transform.scale(
                  scale: widget.section
                      ? 1
                      : YakriMotion.homePanelScale + (1 - YakriMotion.homePanelScale) * progress,
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
