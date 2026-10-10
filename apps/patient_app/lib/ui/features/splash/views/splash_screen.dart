import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/ui/features/splash/widgets/yakri_splash_stage.dart';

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
  bool _finished = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_finished) {
          _finished = true;
          widget.onFinished();
        }
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_started) {
      // Remove movement immediately if accessibility changes during playback.
      // Theme/accessibility rebuilds never restart the brand sequence.
      _reduceMotion = reduceMotion;
      return;
    }
    _started = true;
    _reduceMotion = reduceMotion;
    _controller.duration = reduceMotion ? YakriMotion.reducedMotion : widget.duration;
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => YakriSplashStage(
        key: const Key('yakri-splash'),
        progress: _controller.value,
        reduceMotion: _reduceMotion,
      ),
    ),
  );
}
