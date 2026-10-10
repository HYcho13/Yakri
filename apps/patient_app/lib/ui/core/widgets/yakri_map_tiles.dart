import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

/// Night appearance applies to the basemap only, never markers or drug photos.
class YakriMapTiles extends StatelessWidget {
  const YakriMapTiles({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness != Brightness.dark) return child;
    final palette = context.palette;
    final background = palette.canvas;
    final ink = palette.textSecondary;
    final matrix = <double>[];
    final backgrounds = [background.r, background.g, background.b];
    final inks = [ink.r, ink.g, ink.b];
    for (var i = 0; i < 3; i++) {
      final difference = (inks[i] - backgrounds[i]);
      matrix.addAll([
        -difference * .2126,
        -difference * .7152,
        -difference * .0722,
        0,
        inks[i] * 255,
      ]);
    }
    matrix.addAll([0, 0, 0, 1, 0]);
    return ColorFiltered(colorFilter: ColorFilter.matrix(matrix), child: child);
  }
}
