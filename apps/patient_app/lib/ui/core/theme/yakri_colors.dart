import 'package:flutter/material.dart';

/// 밝기와 무관한 브랜드 색조.
///
/// 라이트/다크에서 값이 달라져야 하는 배경·텍스트·테두리 같은 **역할** 색상은
/// 여기 두지 않고 [YakriPalette]에 둔다. 새 색을 추가하기 전에
/// "브랜드 색조인가, 역할인가"를 먼저 판단한다. (`design/tokens/tokens.json`의 `patientApp.brand` 참고)
abstract final class YakriColors {
  static const inkNavy = Color(0xFF061426);
  static const midnightNavy = Color(0xFF0A1C35);
  static const headerNavy = Color(0xFF12304F);
  static const headerMid = Color(0xFF174760);
  static const headerTeal = Color(0xFF205C75);
  static const mint = Color(0xFF82DAD3);
  static const teal = Color(0xFF53C6C4);
  static const cyan = Color(0xFF62D3FF);
  static const strongCyan = Color(0xFF49C6F5);
}
