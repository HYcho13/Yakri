import 'package:flutter/material.dart';

// Matches motion.splash in design/tokens/tokens.json.
// 2026-11 개편: 리본 캡슐 대신 핀 심볼이 내려앉고 캡슐 구멍이 열린다.
abstract final class YakriSplashStyle {
  /// 핀이 위에서 내려앉는 구간.
  static const drop = Interval(.04, .34, curve: Curves.easeOutBack);

  /// 핀 안의 캡슐 구멍이 열리는 구간.
  static const open = Interval(.22, .44, curve: Curves.easeInOutCubic);
  static const word = Interval(.42, .62, curve: Curves.easeOutCubic);
  static const tagline = Interval(.52, .70, curve: Curves.easeOutCubic);
  static const exit = Interval(.82, 1, curve: Curves.easeInOutCubic);
  static const heroSize = 128.0;
  static const dropDistance = 28.0;
  static const scaleFrom = .82;
  static const wordSize = 44.0;
  static const taglineSize = 14.0;
}
