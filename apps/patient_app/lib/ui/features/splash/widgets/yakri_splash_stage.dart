import 'package:yakri_patient/ui/core/theme/yakri_typography.dart';
import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_splash_style.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_mark.dart';

// The app and interactive previews render this same frame.
class YakriSplashStage extends StatelessWidget {
  const YakriSplashStage({
    required this.progress,
    this.reduceMotion = false,
    super.key,
  });

  final double progress;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    final palette = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final exit = reduceMotion ? Curves.easeInOut.transform(p) : YakriSplashStyle.exit.transform(p);
    final drop = reduceMotion ? 1.0 : YakriSplashStyle.drop.transform(p);
    final open = reduceMotion ? 1.0 : YakriSplashStyle.open.transform(p);
    final word = reduceMotion ? 1.0 : YakriSplashStyle.word.transform(p);
    final tagline = reduceMotion ? 1.0 : YakriSplashStyle.tagline.transform(p);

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
          // 네이티브 런치 화면과 같은 바탕이라 첫 프레임이 튀지 않는다.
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
                              child: Opacity(
                                opacity: drop.clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(0, -YakriSplashStyle.dropDistance * (1 - drop)),
                                  child: Transform.scale(
                                    scale:
                                        YakriSplashStyle.scaleFrom +
                                        (1 - YakriSplashStyle.scaleFrom) * drop,
                                    child: SizedBox.square(
                                      key: const Key('splash-vector-logo'),
                                      dimension: YakriSplashStyle.heroSize,
                                      child: CustomPaint(
                                        painter: YakriMarkPainter(
                                          color: palette.accent,
                                          capsuleProgress: open,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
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
                                    letterSpacing: -2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Opacity(
                              opacity: tagline,
                              child: Text(
                                context.l10n.splashTagline,
                                key: const Key('splash-tagline'),
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: YakriSplashStyle.taglineSize,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: .2,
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
