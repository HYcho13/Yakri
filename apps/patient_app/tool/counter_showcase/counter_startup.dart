import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/ui/features/splash/widgets/yakri_splash_stage.dart';

/// Mounts the terminal immediately, with a cover until its first render is ready.
class CounterStartup extends StatefulWidget {
  const CounterStartup({required this.ready, required this.child, super.key});

  final bool ready;
  final Widget child;

  @override
  State<CounterStartup> createState() => _CounterStartupState();
}

class _CounterStartupState extends State<CounterStartup> with SingleTickerProviderStateMixin {
  static const hold = .8;
  late final _animation = AnimationController(vsync: this, duration: YakriMotion.brandHero);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _animation.animateTo(hold).then((_) {
      if (mounted && widget.ready) _reveal();
    });
  }

  @override
  void didUpdateWidget(CounterStartup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ready && !oldWidget.ready && _animation.value >= hold) _reveal();
  }

  void _reveal() => _animation.forward();

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _animation,
      child: widget.child,
      builder: (context, child) {
        final covered = reduced ? !widget.ready : _animation.value < 1;
        final opacity =
            1 -
            Curves.easeInOutCubic.transform(
              ((_animation.value - hold) / (1 - hold)).clamp(0.0, 1.0),
            );
        return Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              excluding: covered,
              child: IgnorePointer(ignoring: covered, child: child),
            ),
            if (covered)
              IgnorePointer(
                child: Opacity(
                  opacity: reduced ? 1 : opacity,
                  child: YakriSplashStage(
                    key: const Key('yakri-splash'),
                    progress: reduced ? hold : _animation.value.clamp(0.0, hold),
                    reduceMotion: reduced,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
