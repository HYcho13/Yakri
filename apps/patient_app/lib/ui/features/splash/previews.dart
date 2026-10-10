import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/ui/core/theme/yakri_splash_style.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/splash/widgets/yakri_splash_stage.dart';

@Preview(name: 'YakRi · Light · Replay', group: 'Splash', size: Size(390, 920))
Widget splashLightPreview() => const _MotionPreview(dark: false);

@Preview(name: 'YakRi · Dark · Replay', group: 'Splash', size: Size(390, 920))
Widget splashDarkPreview() => const _MotionPreview(dark: true);

@Preview(name: 'YakRi · Slim Light · Replay', group: 'Splash', size: Size(390, 920))
Widget splashSlimLightPreview() =>
    const _MotionPreview(dark: false, ribbonWidth: YakriSplashStyle.slimRibbonWidth);

@Preview(name: 'YakRi · Slim Dark · Replay', group: 'Splash', size: Size(390, 920))
Widget splashSlimDarkPreview() =>
    const _MotionPreview(dark: true, ribbonWidth: YakriSplashStyle.slimRibbonWidth);

class _MotionPreview extends StatefulWidget {
  const _MotionPreview({
    required this.dark,
    this.ribbonWidth = YakriSplashStyle.refinedRibbonWidth,
  });
  final bool dark;
  final double ribbonWidth;

  @override
  State<_MotionPreview> createState() => _MotionPreviewState();
}

class _MotionPreviewState extends State<_MotionPreview> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: YakriMotion.brandHero,
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: widget.dark ? YakriTheme.dark : YakriTheme.light,
    home: Scaffold(
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Column(
          children: [
            Expanded(
              child: YakriSplashStage(progress: _controller.value, ribbonWidth: widget.ribbonWidth),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: '다시 재생',
                  onPressed: YakriButtonHaptics.tap(() => _controller.forward(from: 0)),
                  icon: const Icon(Icons.replay),
                ),
                Expanded(
                  child: Slider(
                    value: _controller.value,
                    onChanged: (value) {
                      _controller.stop();
                      _controller.value = value;
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
