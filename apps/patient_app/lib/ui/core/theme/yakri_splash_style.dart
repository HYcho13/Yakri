import 'package:flutter/material.dart';

// Matches motion.splash in design/tokens/tokens.json.
abstract final class YakriSplashStyle {
  static const originalRibbonWidth = 40.0;
  static const slimRibbonWidth = 32.0;
  static const refinedRibbonWidth = 28.0;
  static const draw = Interval(.02, .43, curve: Curves.easeInOutCubic);
  static const resolve = Interval(.12, .44, curve: Curves.easeInOutCubic);
  static const bridge = Interval(.23, .47, curve: Curves.easeInOutCubic);
  static const word = Interval(.48, .67, curve: Curves.easeOutCubic);
  static const tagline = Interval(.56, .72, curve: Curves.easeOutCubic);
  static const exit = Interval(.82, 1, curve: Curves.easeInOutCubic);
  static const heroSize = 280.0;
  static const wordSize = 48.0;
  static const taglineSize = 14.0;
  static const rotationRadians = -.04;
  static const scaleFrom = .96;
  static const lightRibbon = [Color(0xFF109A90), Color(0xFF38C6B9), Color(0xFF2596D7)];
  static const darkRibbon = [Color(0xFF26D7B1), Color(0xFF43DAD1), Color(0xFF48BFF5)];
}
