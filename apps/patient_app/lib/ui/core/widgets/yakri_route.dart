import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

/// Map touches temporarily reserve horizontal gestures for panning.
class YakriMapInteractionNotification extends Notification {
  const YakriMapInteractionNotification(this.active);
  final bool active;
}

class YakriRoute<T> extends PageRouteBuilder<T> {
  YakriRoute({required WidgetBuilder builder})
    : super(
        transitionDuration: YakriMotion.routeTotal,
        reverseTransitionDuration: YakriMotion.routeTotal,
        opaque: true,
        pageBuilder: (context, animation, secondaryAnimation) =>
            _SwipeBackPage(child: builder(context)),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (MediaQuery.disableAnimationsOf(context)) return child;
          return _YakriRouteTransition(
            animation: animation,
            secondaryAnimation: secondaryAnimation,
            child: child,
          );
        },
      );
}

/// Matches web App.tsx: leave finishes before the replacement begins entering.
class _YakriRouteTransition extends AnimatedWidget {
  _YakriRouteTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  }) : super(listenable: Listenable.merge([animation, secondaryAnimation]));
  final Animation<double> animation, secondaryAnimation;
  final Widget child;
  static const enter = Cubic(0.16, 1, 0.3, 1);
  static const exit = Cubic(0.4, 0, 1, 1);
  static double unit(double value) => value.clamp(0, 1);

  @override
  Widget build(BuildContext context) {
    const split = YakriMotion.phaseOutEnd;
    final reversing = animation.status == AnimationStatus.reverse;
    final uncovering = secondaryAnimation.status == AnimationStatus.reverse;
    final incoming = enter.transform(unit((animation.value - split) / (1 - split)));
    final leaving = exit.transform(unit((1 - animation.value) / split));
    final covering = exit.transform(unit(secondaryAnimation.value / split));
    final revealing = enter.transform(unit((1 - secondaryAnimation.value - split) / (1 - split)));
    final ownOpacity = reversing ? 1 - leaving : incoming;
    final opacity = ownOpacity * (uncovering ? revealing : 1 - covering);
    final offset = reversing
        ? YakriMotion.routeExitOffset * leaving
        : YakriMotion.routeEnterOffset * (1 - incoming);
    final scale = reversing
        ? 1 + (YakriMotion.routeExitScale - 1) * leaving
        : YakriMotion.routeEnterScale + (1 - YakriMotion.routeEnterScale) * incoming;
    final coveredOffset = uncovering
        ? YakriMotion.routeEnterOffset * (1 - revealing)
        : YakriMotion.routeExitOffset * covering;
    final coveredScale = uncovering
        ? YakriMotion.routeEnterScale + (1 - YakriMotion.routeEnterScale) * revealing
        : 1 + (YakriMotion.routeExitScale - 1) * covering;
    final blur =
        (reversing ? 2 * leaving : 5 * (1 - incoming)) +
        (uncovering ? 5 * (1 - revealing) : 2 * covering);
    final canvasOpacity = reversing
        ? 1 - enter.transform(unit((1 - animation.value - split) / (1 - split)))
        : exit.transform(unit(animation.value / split));
    return AbsorbPointer(
      absorbing: animation.status != AnimationStatus.completed || secondaryAnimation.value > 0,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Opacity(
            opacity: canvasOpacity,
            child: ColoredBox(color: context.palette.canvas),
          ),
          ExcludeSemantics(
            excluding: opacity == 0 || secondaryAnimation.value > 0,
            child: Opacity(
              key: const Key('yakri-route-opacity'),
              opacity: opacity,
              child: Transform.translate(
                key: const Key('yakri-route-translation'),
                offset: Offset(0, offset + coveredOffset),
                child: Transform.scale(
                  key: const Key('yakri-route-scale'),
                  scale: scale * coveredScale,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(
                      sigmaX: blur,
                      sigmaY: blur,
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps the root MaterialPageRoute from introducing a platform-specific
/// secondary slide while YakriRoute uses the web transition.
class YakriPageTransitionsBuilder extends PageTransitionsBuilder {
  const YakriPageTransitionsBuilder();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return _YakriRouteTransition(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      child: child,
    );
  }
}

/// A completed rightward swipe invokes the normal, guarded pop transition.
/// Descendant horizontal recognizers (chips, zoom) win their gesture arena.
class _SwipeBackPage extends StatefulWidget {
  const _SwipeBackPage({required this.child});
  final Widget child;
  @override
  State<_SwipeBackPage> createState() => _SwipeBackPageState();
}

class _SwipeBackPageState extends State<_SwipeBackPage> {
  double _distance = 0;
  bool _allowed = false;
  bool _popping = false;
  bool _mapInteracting = false;

  bool get _canStart {
    final route = ModalRoute.of(context);
    final focusContext = FocusManager.instance.primaryFocus?.context;
    final editing =
        focusContext?.widget is EditableText ||
        focusContext?.findAncestorWidgetOfExactType<EditableText>() != null;
    return !_popping &&
        !_mapInteracting &&
        !editing &&
        MediaQuery.viewInsetsOf(context).bottom == 0 &&
        route != null &&
        route.isCurrent &&
        !route.isFirst &&
        route.animation?.status == AnimationStatus.completed;
  }

  Future<void> _finish(DragEndDetails details) async {
    final width = MediaQuery.sizeOf(context).width;
    final threshold = (width * 0.22).clamp(72.0, 140.0);
    final fast = (details.primaryVelocity ?? 0) >= 650 && _distance >= 32;
    if (!_allowed || !_canStart || (_distance < threshold && !fast)) return;
    _popping = true;
    try {
      // maybePop preserves PopScope confirmations and blocked routes.
      await Navigator.of(context).maybePop();
    } finally {
      if (mounted) _popping = false;
    }
  }

  @override
  Widget build(BuildContext context) => NotificationListener<YakriMapInteractionNotification>(
    onNotification: (event) {
      if (mounted && _mapInteracting != event.active) {
        setState(() => _mapInteracting = event.active);
      }
      return false;
    },
    child: GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _mapInteracting
          ? null
          : (_) {
              _distance = 0;
              _allowed = _canStart;
            },
      onHorizontalDragUpdate: _mapInteracting
          ? null
          : (details) {
              _distance += details.primaryDelta ?? 0;
            },
      onHorizontalDragEnd: _mapInteracting ? null : _finish,
      onHorizontalDragCancel: () {
        _allowed = false;
        _distance = 0;
      },
      child: widget.child,
    ),
  );
}
