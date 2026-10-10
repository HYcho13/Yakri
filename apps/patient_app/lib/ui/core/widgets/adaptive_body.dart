import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_scroll_edges.dart';

class AdaptiveBody extends StatelessWidget {
  const AdaptiveBody({required this.child, super.key, this.maxWidth = 720});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth >= 700 ? 32.0 : 20.0;
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: YakriScrollEdges(child: child),
            ),
          ),
        );
      },
    );
  }
}
