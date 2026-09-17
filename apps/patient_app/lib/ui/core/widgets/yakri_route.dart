import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';

class YakriRoute<T> extends PageRouteBuilder<T> {
  YakriRoute({required WidgetBuilder builder})
    : super(
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        opaque: true,
        pageBuilder: (context, animation, secondaryAnimation) => builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curve = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return ColoredBox(
            color: YakriColors.canvas,
            child: FadeTransition(
              opacity: curve,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.025, 0.018),
                  end: Offset.zero,
                ).animate(curve),
                child: child,
              ),
            ),
          );
        },
      );
}
