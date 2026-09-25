import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

class YakriRoute<T> extends PageRouteBuilder<T> {
  YakriRoute({required WidgetBuilder builder})
    : super(
        transitionDuration: YakriMotion.routeForward,
        reverseTransitionDuration: YakriMotion.routeReverse,
        opaque: true,
        pageBuilder: (context, animation, secondaryAnimation) => builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final reduceMotion = MediaQuery.disableAnimationsOf(context);
          if (reduceMotion) {
            return ColoredBox(color: context.palette.canvas, child: child);
          }

          return ColoredBox(
            color: context.palette.canvas,
            child: _YakriRouteTransition(
              animation: animation,
              secondaryAnimation: secondaryAnimation,
              child: child,
            ),
          );
        },
      );
}

/// 이 라우트 자신의 등장·퇴장(`animation`)과, 위에 다른 라우트가 쌓이거나
/// 걷히면서 이 라우트가 가려지거나 다시 드러나는 상태(`secondaryAnimation`)를
/// 함께 반영한다. `secondaryAnimation`을 쓰지 않으면 새 화면이 들어오는 동안
/// 아래 화면이 정지된 채 그대로 남아 있어 두 화면이 겹쳐 보인다.
class _YakriRouteTransition extends AnimatedWidget {
  _YakriRouteTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  }) : super(listenable: Listenable.merge([animation, secondaryAnimation]));

  static const _enterCurve = Cubic(0.16, 1, 0.3, 1);
  static const _exitCurve = Cubic(0.4, 0, 1, 1);

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isLeaving = animation.status == AnimationStatus.reverse;
    final progress = (isLeaving ? _exitCurve : _enterCurve).transform(
      animation.value,
    );
    final offsetY = isLeaving
        ? YakriMotion.routeExitOffset * (1 - progress)
        : YakriMotion.routeEnterOffset * (1 - progress);
    final initialScale = isLeaving ? YakriMotion.routeExitScale : YakriMotion.routeEnterScale;
    final scale = initialScale + ((1 - initialScale) * progress);

    // 위에 새 라우트가 쌓이는 동안(0→1)이나 그 라우트가 걷히며 다시
    // 드러나는 동안(1→0) 이 화면을 부드럽게 가리거나 되살린다. 화면 전체를
    // 한 번에 바꾸는 설계라 이동·확대 없이 페이드만 적용해 축을 하나로 유지한다.
    final coveredOpacity = 1 - _exitCurve.transform(secondaryAnimation.value);

    return Opacity(
      key: const Key('yakri-route-opacity'),
      opacity: (progress.clamp(0.0, 1.0) * coveredOpacity).clamp(0.0, 1.0),
      child: Transform.translate(
        key: const Key('yakri-route-translation'),
        offset: Offset(0, offsetY),
        child: Transform.scale(
          key: const Key('yakri-route-scale'),
          scale: scale,
          child: child,
        ),
      ),
    );
  }
}
