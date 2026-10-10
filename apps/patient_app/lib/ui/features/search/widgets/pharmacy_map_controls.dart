import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';

/// Explicit controls complement pinch gestures and restore the pharmacy overview.
class PharmacyMapControls extends StatelessWidget {
  const PharmacyMapControls({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
    super.key,
  });
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onReset;
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: '지도 확대',
          onPressed: YakriButtonHaptics.tap(onZoomIn),
          icon: const Icon(Icons.add_rounded),
        ),
        IconButton(
          tooltip: '지도 축소',
          onPressed: YakriButtonHaptics.tap(onZoomOut),
          icon: const Icon(Icons.remove_rounded),
        ),
        IconButton(
          tooltip: '주변 약국 전체 보기',
          onPressed: YakriButtonHaptics.tap(onReset),
          icon: const Icon(Icons.center_focus_strong_rounded),
        ),
      ],
    ),
  );
}
