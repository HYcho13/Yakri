import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';

/// Previous content clears before new text appears. No simultaneous text layers.
class YakriContentSwitcher extends StatelessWidget {
  const YakriContentSwitcher({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : YakriMotion.contentSwap,
    reverseDuration: Duration.zero,
    layoutBuilder: (current, previous) => current ?? const SizedBox.shrink(),
    transitionBuilder: (child, animation) => YakriFadeThrough(animation: animation, child: child),
    child: child,
  );
}

class YakriFadeThrough extends AnimatedWidget {
  const YakriFadeThrough({
    required this.animation,
    required this.child,
    this.fadeKey,
    this.webMotion = false,
    this.spatialMotion = true,
    super.key,
  }) : super(listenable: animation);
  final Animation<double> animation;
  final Widget child;
  final Key? fadeKey;
  final bool webMotion;
  final bool spatialMotion;

  @override
  Widget build(BuildContext context) {
    final outgoing = animation.status == AnimationStatus.reverse;
    final phase = webMotion ? YakriMotion.phaseOutEnd : 0.3;
    final leave = const Cubic(0.4, 0, 1, 1).transform(((1 - animation.value) / phase).clamp(0, 1));
    final arrive = const Cubic(
      0.16,
      1,
      0.3,
      1,
    ).transform(((animation.value - phase) / (1 - phase)).clamp(0, 1));
    final contentProgress = const Cubic(0.16, 1, 0.3, 1).transform(animation.value);
    final opacity = webMotion ? (outgoing ? 1 - leave : arrive) : contentProgress;
    Widget content = MediaQuery.disableAnimationsOf(context)
        ? child
        : Transform.translate(
            offset: Offset(
              0,
              webMotion ? 0 : YakriMotion.contentEnterOffset * (1 - contentProgress),
            ),
            child: child,
          );
    if (webMotion && spatialMotion && !MediaQuery.disableAnimationsOf(context)) {
      final blur = outgoing ? 2 * leave : 5 * (1 - arrive);
      content = Transform.translate(
        offset: Offset(
          0,
          outgoing
              ? YakriMotion.routeExitOffset * leave
              : YakriMotion.routeEnterOffset * (1 - arrive),
        ),
        child: Transform.scale(
          scale: outgoing
              ? 1 + (YakriMotion.routeExitScale - 1) * leave
              : YakriMotion.routeEnterScale + (1 - YakriMotion.routeEnterScale) * arrive,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: child,
          ),
        ),
      );
    }
    return ExcludeSemantics(
      excluding: outgoing || opacity == 0,
      child: AbsorbPointer(
        absorbing: animation.status != AnimationStatus.completed,
        child: FadeTransition(
          key: fadeKey,
          opacity: AlwaysStoppedAnimation(opacity),
          child: content,
        ),
      ),
    );
  }
}
