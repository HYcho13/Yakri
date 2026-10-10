import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_map_style.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

/// Small map artwork inside a larger transparent touch target.
class PharmacyMapPin extends StatelessWidget {
  const PharmacyMapPin({
    required this.label,
    required this.onTap,
    this.count = 1,
    this.selected = false,
    super.key,
  });
  final String label;
  final VoidCallback onTap;
  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: YakriButtonHaptics.tap(onTap),
          child: Center(
            child: Container(
              width: count > 1 ? YakriMapStyle.clusterDiameter : YakriMapStyle.pinDiameter,
              height: count > 1 ? YakriMapStyle.clusterDiameter : YakriMapStyle.pinDiameter,
              decoration: BoxDecoration(
                color: palette.accent,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  if (selected)
                    BoxShadow(color: palette.accent.withValues(alpha: 0.25), spreadRadius: 4),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: count > 1
                    ? Text(
                        '$count',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          color: palette.canvas,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : Icon(
                        selected ? Icons.check_rounded : Icons.add_rounded,
                        size: YakriMapStyle.pinIconSize,
                        color: palette.canvas,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
