import 'package:yakri_patient/ui/core/theme/yakri_typography.dart';

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_glass_style.dart';

/// 화면 상단 바.
///
/// Content stays on the page canvas; navigation actions are compact controls.
class YakriAppBar extends AppBar {
  YakriAppBar({
    required BuildContext context,
    required super.title,
    bool translucent = false,
    Color? backgroundColor,
    super.actions,
    Widget? leading,
    super.automaticallyImplyLeading = true,
    super.key,
  }) : super(
         leading:
             leading ??
             (automaticallyImplyLeading && (ModalRoute.of(context)?.impliesAppBarDismissal ?? false)
                 ? IconButton(
                     tooltip:
                         ModalRoute.of(context) is PageRoute &&
                             (ModalRoute.of(context)! as PageRoute).fullscreenDialog
                         ? MaterialLocalizations.of(context).closeButtonTooltip
                         : MaterialLocalizations.of(context).backButtonTooltip,
                     icon:
                         ModalRoute.of(context) is PageRoute &&
                             (ModalRoute.of(context)! as PageRoute).fullscreenDialog
                         ? const Icon(Icons.close)
                         : const BackButtonIcon(),
                     onPressed: YakriButtonHaptics.tap(() => Navigator.of(context).maybePop()),
                   )
                 : null),
         backgroundColor: translucent
             ? Colors.transparent
             : backgroundColor ?? context.palette.canvas,
         flexibleSpace: translucent ? const _FeatheredGlassHeader() : null,
         foregroundColor: context.palette.textPrimary,
         elevation: 0,
         scrolledUnderElevation: 0,
         surfaceTintColor: Colors.transparent,
         titleTextStyle: TextStyle(
           color: context.palette.textPrimary,
           fontFamily: YakriTypography.primaryFamily,
           fontSize: 18,
           fontWeight: FontWeight.w700,
           letterSpacing: -0.5,
         ),
       );
}

/// Fade the filtered layer itself, so blur does not end at a hard horizontal edge.
class _FeatheredGlassHeader extends StatelessWidget {
  const _FeatheredGlassHeader();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final reduceEffects = MediaQuery.disableAnimationsOf(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: -YakriGlassStyle.headerFeatherHeight,
          child: ClipRect(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Colors.white, Colors.transparent],
                stops: [
                  0,
                  ((bounds.height - YakriGlassStyle.headerFeatherHeight) / bounds.height).clamp(
                    0,
                    1,
                  ),
                  1,
                ],
              ).createShader(bounds),
              child: BackdropFilter(
                blendMode: BlendMode.src,
                filter: ImageFilter.blur(
                  sigmaX: reduceEffects ? 0 : YakriGlassStyle.headerBlurSigma,
                  sigmaY: reduceEffects ? 0 : YakriGlassStyle.headerBlurSigma,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        palette.canvas.withValues(alpha: dark ? 0.96 : 0.95),
                        palette.canvas.withValues(alpha: dark ? 0.94 : 0.92),
                        palette.canvas.withValues(alpha: 0.90),
                      ],
                    ),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
