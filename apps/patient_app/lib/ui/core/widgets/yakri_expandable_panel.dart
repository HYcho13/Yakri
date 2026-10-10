import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';

/// Height, slide and opacity share one timeline so surrounding layout moves once.
class YakriExpandablePanel extends StatelessWidget {
  const YakriExpandablePanel({required this.expanded, required this.child, super.key});
  final bool expanded;
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: expanded ? 1 : 0),
    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : YakriMotion.contentSwap,
    curve: const Cubic(.16, 1, .3, 1),
    child: child,
    builder: (context, progress, child) {
      if (progress == 0) return const SizedBox.shrink();
      return IgnorePointer(
        ignoring: !expanded,
        child: ExcludeSemantics(
          excluding: !expanded,
          child: ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: progress,
              child: Opacity(
                opacity: progress,
                child: Transform.translate(
                  offset: Offset(0, YakriMotion.contentEnterOffset * (1 - progress)),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
