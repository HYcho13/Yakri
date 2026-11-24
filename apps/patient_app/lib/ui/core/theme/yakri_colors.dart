import 'package:flutter/material.dart';

/// 밝기와 무관한 브랜드 색조.
///
/// 라이트/다크에서 값이 달라져야 하는 배경·텍스트·테두리 같은 **역할** 색상은
/// 여기 두지 않고 [YakriPalette]에 둔다. 새 색을 추가하기 전에
/// "브랜드 색조인가, 역할인가"를 먼저 판단한다. (`design/tokens/tokens.json`의 `patientApp.brand` 참고)
///
/// 2026-11 개편: 청록·남색 브랜드를 파란 단일 강조색으로 바꿨다. 아이콘 그리드의 보조 색조는
/// 아이콘 배경에만 쓰고 텍스트나 버튼에는 쓰지 않는다.
abstract final class YakriColors {
  /// 로고·앱 아이콘·스플래시의 기본 파랑.
  static const blue = Color(0xFF3182F6);
  static const blueDeep = Color(0xFF1B64DA);
  static const blueLight = Color(0xFF9CC2FF);

  /// 어두운 배너·카메라 화면 바탕.
  static const graphite = Color(0xFF333D4B);

  /// 아이콘 그리드 색조 (영업 중·야간·휴일·단골 등).
  static const green = Color(0xFF2FBF71);
  static const indigo = Color(0xFF7C7CF0);
  static const orange = Color(0xFFFF9F43);
  static const yellow = Color(0xFFFFC21A);
  static const teal = Color(0xFF38C3B9);
}
