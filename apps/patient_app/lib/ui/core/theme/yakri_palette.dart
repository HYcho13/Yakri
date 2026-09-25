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

  /// 강조 채움(기본 버튼 배경, 순위 아바타 등)과 그 위 글자색.
  final Color fillStrong;
  final Color onFillStrong;

  /// 편집형 제목·번호의 강조색. 웹 `intro.css` 의 `--intro-green` 과 같은 값이다.
  final Color accent;

  /// 두 모드 모두 어두운 브랜드 패널(안내 카드, 타이머, 개인정보 결과 등).
  ///
  /// 라이트에서 면 대비로 강조되던 영역이라 다크에서도 어두워야 한다.
  /// 다크에서는 캔버스보다 한 단계 밝혀 눌린 판이 아니라 떠 있는 판으로 읽히게 한다.
  final Color band;
  final Color onBand;
  final Color onBandMuted;

  static const light = YakriPalette(
    canvas: Color(0xFFF5F7FB),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEDF2F8),
    roadIvory: Color(0xFFFFF8E8),
    mintSoft: Color(0xFFE4F7F2),
    navySoft: Color(0xFFE8F1FF),
    textPrimary: Color(0xFF17212F),
    textSecondary: Color(0xFF5C6B7B),
    border: Color(0xFFDAE3EE),
    success: Color(0xFF16875B),
    warning: Color(0xFFC46A09),
    danger: Color(0xFFCC3D4A),
    fillStrong: Color(0xFF246CF6),
    onFillStrong: Color(0xFFFFFFFF),
    accent: Color(0xFF246CF6),
    band: Color(0xFF14253D),
    onBand: Color(0xFFFFFFFF),
    onBandMuted: Color(0xFFB9C8D9),
  );

  /// 단순 반전이 아니라 어두운 배경에서의 대비를 다시 맞춘 값이다.
  /// 조제 상태 배지가 success/warning/danger를 쓰므로 대비가 무너지면 안 된다.
  static const dark = YakriPalette(
    canvas: Color(0xFF0B111C),
    surface: Color(0xFF192436),
    surfaceMuted: Color(0xFF223249),
    roadIvory: Color(0xFF2A2417),
    mintSoft: Color(0xFF14392F),
    navySoft: Color(0xFF1A3353),
    textPrimary: Color(0xFFF5F8FC),
    textSecondary: Color(0xFFB2C2D3),
    border: Color(0xFF32465D),
    success: Color(0xFF4ADE9B),
    warning: Color(0xFFF5A524),
    danger: Color(0xFFFF7A85),
    fillStrong: Color(0xFF8CB7FF),
    onFillStrong: Color(0xFF081A34),
    accent: Color(0xFF8CB7FF),
    band: Color(0xFF1B2C43),
    onBand: Color(0xFFFFFFFF),
    onBandMuted: Color(0xFFC2D0DD),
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
