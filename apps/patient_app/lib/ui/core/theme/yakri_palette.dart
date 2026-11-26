import 'package:flutter/material.dart';

/// 밝기에 따라 값이 바뀌는 역할 색상.
///
/// `design/tokens/tokens.json`의 `patientApp.light` / `patientApp.dark`와 1:1로 대응한다.
/// 화면에서는 `context.palette.textSecondary`처럼 읽는다.
@immutable
class YakriPalette extends ThemeExtension<YakriPalette> {
  const YakriPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.roadIvory,
    required this.mintSoft,
    required this.navySoft,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.success,
    required this.warning,
    required this.danger,
    required this.fillStrong,
    required this.onFillStrong,
    required this.accent,
    required this.band,
    required this.onBand,
    required this.onBandMuted,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color roadIvory;
  final Color mintSoft;
  final Color navySoft;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color success;
  final Color warning;
  final Color danger;

  /// 강조 채움(기본 버튼 배경 등)과 그 위 글자색. 2026-11 개편부터 파란 단일 강조색을 쓴다.
  /// 색 값은 HTML 목업과 같다(#3182F6, 다크 #4C93FF 위 흰 글자). 흰 글자 대비가 4.5:1보다 낮아
  /// 버튼 글자는 17px 굵게 이상으로만 쓴다.
  final Color fillStrong;
  final Color onFillStrong;

  /// 링크·선택·포커스의 파란 강조색. 기본 버튼과 같은 색이다.
  final Color accent;

  /// 두 모드 모두 어두운 회색 패널(배너, 안내 카드, 타이머 등).
  ///
  /// 라이트에서 면 대비로 강조되던 영역이라 다크에서도 어두워야 한다.
  /// 다크에서는 캔버스보다 한 단계 밝혀 눌린 판이 아니라 떠 있는 판으로 읽히게 한다.
  final Color band;
  final Color onBand;
  final Color onBandMuted;

  static const light = YakriPalette(
    canvas: Color(0xFFF2F4F6),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF4F5F7),
    roadIvory: Color(0xFFFFF8E8),
    mintSoft: Color(0xFFE8F3FF),
    navySoft: Color(0xFFEEF1F5),
    textPrimary: Color(0xFF191F28),
    textSecondary: Color(0xFF8B95A1),
    border: Color(0xFFE5E8EB),
    success: Color(0xFF03A94D),
    warning: Color(0xFFF27A00),
    danger: Color(0xFFF04452),
    fillStrong: Color(0xFF3182F6),
    onFillStrong: Color(0xFFFFFFFF),
    accent: Color(0xFF3182F6),
    band: Color(0xFF333D4B),
    onBand: Color(0xFFFFFFFF),
    onBandMuted: Color(0xFFC9CED6),
  );

  /// 단순 반전이 아니라 어두운 배경에서의 대비를 다시 맞춘 값이다.
  /// 조제 상태 배지가 success/warning/danger를 쓰므로 대비가 무너지면 안 된다.
  static const dark = YakriPalette(
    canvas: Color(0xFF101013),
    surface: Color(0xFF17171C),
    surfaceMuted: Color(0xFF22232A),
    roadIvory: Color(0xFF2A2415),
    mintSoft: Color(0xFF1C2A40),
    navySoft: Color(0xFF22252C),
    textPrimary: Color(0xFFF2F4F6),
    textSecondary: Color(0xFF7E8792),
    border: Color(0xFF2E3038),
    success: Color(0xFF2FCB76),
    warning: Color(0xFFFF9F43),
    danger: Color(0xFFFF6B76),
    fillStrong: Color(0xFF4C93FF),
    onFillStrong: Color(0xFFFFFFFF),
    accent: Color(0xFF4C93FF),
    band: Color(0xFF2A2D35),
    onBand: Color(0xFFFFFFFF),
    onBandMuted: Color(0xFFB0B8C1),
  );

  @override
  YakriPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceMuted,
    Color? roadIvory,
    Color? mintSoft,
    Color? navySoft,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? success,
    Color? warning,
    Color? danger,
    Color? fillStrong,
    Color? onFillStrong,
    Color? accent,
    Color? band,
    Color? onBand,
    Color? onBandMuted,
  }) {
    return YakriPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      roadIvory: roadIvory ?? this.roadIvory,
      mintSoft: mintSoft ?? this.mintSoft,
      navySoft: navySoft ?? this.navySoft,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      fillStrong: fillStrong ?? this.fillStrong,
      onFillStrong: onFillStrong ?? this.onFillStrong,
      accent: accent ?? this.accent,
      band: band ?? this.band,
      onBand: onBand ?? this.onBand,
      onBandMuted: onBandMuted ?? this.onBandMuted,
    );
  }

  @override
  YakriPalette lerp(ThemeExtension<YakriPalette>? other, double t) {
    if (other is! YakriPalette) return this;
    return YakriPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      roadIvory: Color.lerp(roadIvory, other.roadIvory, t)!,
      mintSoft: Color.lerp(mintSoft, other.mintSoft, t)!,
      navySoft: Color.lerp(navySoft, other.navySoft, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      fillStrong: Color.lerp(fillStrong, other.fillStrong, t)!,
      onFillStrong: Color.lerp(onFillStrong, other.onFillStrong, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      band: Color.lerp(band, other.band, t)!,
      onBand: Color.lerp(onBand, other.onBand, t)!,
      onBandMuted: Color.lerp(onBandMuted, other.onBandMuted, t)!,
    );
  }
}

extension YakriPaletteContext on BuildContext {
  /// 현재 밝기의 역할 색상. 테마에 확장이 등록돼 있지 않으면 라이트를 쓴다.
  YakriPalette get palette => Theme.of(this).extension<YakriPalette>() ?? YakriPalette.light;
}
