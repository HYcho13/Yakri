import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_glass_style.dart';

/// Softens only scrollable viewport edges with content beyond that edge.
/// The overlay never intercepts input or removes content from semantics.
class YakriScrollEdges extends StatefulWidget {
  const YakriScrollEdges({required this.child, super.key});
  final Widget child;
  @override
  State<YakriScrollEdges> createState() => _YakriScrollEdgesState();
}

class _YakriScrollEdgesState extends State<YakriScrollEdges> {
  bool _top = false;
  bool _bottom = false;
  bool _pendingTop = false;
  bool _pendingBottom = false;
  bool _updateScheduled = false;
  void _update(ScrollMetrics metrics, int depth) {
    if (depth != 0 || metrics.axis != Axis.vertical) return;
    final top = metrics.extentBefore > .5;
    final bottom = metrics.extentAfter > .5;
    _pendingTop = top;
    _pendingBottom = bottom;
    if (_updateScheduled || (top == _top && bottom == _bottom)) return;
    _updateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateScheduled = false;
      if (!mounted || (_pendingTop == _top && _pendingBottom == _bottom)) return;
      setState(() {
        _top = _pendingTop;
        _bottom = _pendingBottom;
      });
    });
  }

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollMetricsNotification>(
    onNotification: (notification) {
      _update(notification.metrics, notification.depth);
      return false;
    },
    child: NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        _update(notification.metrics, notification.depth);
        return false;
      },
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          if (_top) _edge(context, true),
          if (_bottom) _edge(context, false),
        ],
      ),
    ),
  );
  Widget _edge(BuildContext context, bool top) => Positioned(
    top: top ? 0 : null,
    bottom: top ? null : 0,
    left: 0,
    right: 0,
    height: YakriGlassStyle.scrollEdgeHeight,
    child: IgnorePointer(
      child: ExcludeSemantics(
        child: DecoratedBox(
          key: Key(top ? 'scroll-edge-top' : 'scroll-edge-bottom'),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
              end: top ? Alignment.bottomCenter : Alignment.topCenter,
              colors: [context.palette.canvas, context.palette.canvas.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    ),
  );
}
