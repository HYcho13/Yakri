import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

/// A restrained translucent surface for controls that sit above app content.
///
/// Long form text and medical status stay on opaque surfaces for legibility.
class YakriGlassSurface extends StatelessWidget {
  const YakriGlassSurface({
    required this.child,
    super.key,
    this.borderRadius = BorderRadius.zero,
    this.showShadow = false,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: reduceMotion ? 0 : 16,
          sigmaY: reduceMotion ? 0 : 16,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(
              color: dark
                  ? palette.border.withValues(alpha: 0.8)
                  : Colors.white.withValues(alpha: 0.88),
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                palette.surface.withValues(alpha: dark ? 0.84 : 0.9),
                palette.surfaceMuted.withValues(alpha: dark ? 0.68 : 0.76),
              ],
            ),
            boxShadow: showShadow
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: dark ? 0.22 : 0.07),
                      blurRadius: 26,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}
