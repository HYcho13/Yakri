import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

/// Theme-colored rendering of the source mark, without its white rectangle.
/// The original GIF asset and its lettering/layout are preserved.
class MfdsSourceMark extends StatelessWidget {
  const MfdsSourceMark({super.key});

  @override
  Widget build(BuildContext context) {
    final color = context.palette.textPrimary;
    return ColorFiltered(
      // White pixels become transparent; darker ink becomes the theme color.
      // Using source alpha also preserves already-transparent GIF pixels.
      colorFilter: ColorFilter.matrix([
        0,
        0,
        0,
        0,
        color.r * 255,
        0,
        0,
        0,
        0,
        color.g * 255,
        0,
        0,
        0,
        0,
        color.b * 255,
        -0.2126,
        -0.7152,
        -0.0722,
        1,
        0,
      ]),
      child: Image.asset(
        'assets/images/mfds-source-logo.gif',
        width: 230,
        semanticLabel: '데이터 제공기관 식품의약품안전처',
      ),
    );
  }
}
