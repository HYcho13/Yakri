import 'package:flutter/widgets.dart';

/// 모서리 둥글기. `design/tokens/tokens.json`의 `patientApp.radius`와 1:1로 대응한다.
///
/// 모바일 컨트롤은 둥글기를 일정하게 유지한다.
abstract final class YakriRadius {
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 30.0;
  static const pill = 999.0;

  /// 그룹 카드(흰 섹션)와 바텀시트 윗모서리. iOS 스타일 개편(2026-11)에서 추가.
  static const card = 22.0;
  static const sheet = 28.0;

  static BorderRadius get smAll => BorderRadius.circular(sm);
  static BorderRadius get mdAll => BorderRadius.circular(md);
  static BorderRadius get lgAll => BorderRadius.circular(lg);
  static BorderRadius get xlAll => BorderRadius.circular(xl);
  static BorderRadius get pillAll => BorderRadius.circular(pill);
  static BorderRadius get cardAll => BorderRadius.circular(card);
}
