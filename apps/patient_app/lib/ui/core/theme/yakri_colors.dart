import 'package:flutter/material.dart';

/// 밝기와 무관한 브랜드 색조.
///
/// 라이트/다크에서 값이 달라져야 하는 배경·텍스트·테두리 같은 **역할** 색상은
/// 여기 두지 않고 [YakriPalette]에 둔다. 새 색을 추가하기 전에
/// "브랜드 색조인가, 역할인가"를 먼저 판단한다. (`design/tokens/tokens.json`의 `patientApp.brand` 참고)
abstract final class YakriColors {
  static const inkNavy = Color(0xFF14253D);
  static const midnightNavy = Color(0xFF0B1C35);
  static const headerNavy = Color(0xFF18345D);
  static const headerMid = Color(0xFF2457A8);
  static const headerTeal = Color(0xFF3477E7);
  static const mint = Color(0xFF9AC4FF);
  static const teal = Color(0xFF246CF6);
  static const cyan = Color(0xFF82D2FF);
  static const strongCyan = Color(0xFF58B8FF);
}
