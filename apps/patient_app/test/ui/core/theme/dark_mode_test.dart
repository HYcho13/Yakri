import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';

/// WCAG 상대 명도.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// 두 색의 대비비(1~21). AA 본문 기준은 4.5.
double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('라이트와 다크는 같은 역할을 서로 다른 값으로 정의한다', () {
    expect(YakriPalette.light.canvas, isNot(YakriPalette.dark.canvas));
    expect(YakriPalette.light.textPrimary, isNot(YakriPalette.dark.textPrimary));
    expect(YakriPalette.light.fillStrong, isNot(YakriPalette.dark.fillStrong));
  });

  test('두 테마 모두 팔레트 확장을 등록한다', () {
    expect(YakriTheme.light.extension<YakriPalette>(), YakriPalette.light);
    expect(YakriTheme.dark.extension<YakriPalette>(), YakriPalette.dark);
    expect(YakriTheme.dark.brightness, Brightness.dark);
    expect(YakriTheme.dark.scaffoldBackgroundColor, YakriPalette.dark.canvas);
  });

  test('다크에서 본문 텍스트가 WCAG AA 대비를 넘는다', () {
    const p = YakriPalette.dark;
    expect(_contrast(p.textPrimary, p.canvas), greaterThan(4.5));
    expect(_contrast(p.textPrimary, p.surface), greaterThan(4.5));
    expect(_contrast(p.textSecondary, p.canvas), greaterThan(4.5));
    expect(_contrast(p.textSecondary, p.surface), greaterThan(4.5));
  });

  test('다크에서 조제 상태 색이 대비를 잃지 않는다', () {
    // 상태 배지는 법적으로 정확해야 한다. 라이트 값을 그대로 쓰면 여기서 깨진다.
    const p = YakriPalette.dark;
    expect(_contrast(p.success, p.surface), greaterThan(4.5));
    expect(_contrast(p.warning, p.surface), greaterThan(4.5));
    expect(_contrast(p.danger, p.surface), greaterThan(4.5));
  });

  test('다크에서 기본 버튼 글자가 배경 위에서 읽힌다', () {
    const p = YakriPalette.dark;
    // 목업 색(#4C93FF 위 흰 글자)을 그대로 쓴다. 버튼 글자는 굵은 큰 글자 기준 3:1 이상이다.
    expect(_contrast(p.onFillStrong, p.fillStrong), greaterThan(3.0));
  });

  test('환자 앱 색은 HTML 목업과 같다', () {
    expect(YakriPalette.light.canvas, const Color(0xFFF2F4F6));
    expect(YakriPalette.light.surface, const Color(0xFFFFFFFF));
    expect(YakriPalette.light.surfaceMuted, const Color(0xFFF4F5F7));
    expect(YakriPalette.light.textPrimary, const Color(0xFF191F28));
    expect(YakriPalette.light.textSecondary, const Color(0xFF8B95A1));
    expect(YakriPalette.light.border, const Color(0xFFE5E8EB));
    expect(YakriPalette.light.fillStrong, const Color(0xFF3182F6));
    expect(YakriPalette.light.accent, YakriPalette.light.fillStrong);
    expect(YakriPalette.dark.canvas, const Color(0xFF101013));
    expect(YakriPalette.dark.surface, const Color(0xFF17171C));
    expect(YakriPalette.dark.fillStrong, const Color(0xFF4C93FF));
    expect(YakriPalette.dark.accent, YakriPalette.dark.fillStrong);
    // 다크 면은 살짝 푸른 회색이라 순수 회색보다 덜 탁해 보인다.
    expect(YakriPalette.dark.surface.b, greaterThan(YakriPalette.dark.surface.g));
    expect(YakriPalette.dark.surfaceMuted.b, greaterThan(YakriPalette.dark.surfaceMuted.g));
  });

  test('두 모드의 주요 버튼과 강조 글자가 충분히 읽힌다', () {
    for (final p in [YakriPalette.light, YakriPalette.dark]) {
      // 2026-11-26 목업 색 통일: 파랑 위 흰 글자·흰 면 위 파랑은 굵은 글자 기준 3:1 이상.
      expect(_contrast(p.onFillStrong, p.fillStrong), greaterThan(3.0));
      expect(_contrast(p.accent, p.surface), greaterThan(3.0));
    }
  });

  testWidgets('시스템이 다크면 다크 팔레트가 내려온다', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(platformBrightness: Brightness.dark),
        child: MaterialApp(
          theme: YakriTheme.light,
          darkTheme: YakriTheme.dark,
          themeMode: ThemeMode.system,
          home: Builder(
            builder: (context) => Scaffold(
              body: Text(
                '색',
                style: TextStyle(color: context.palette.textPrimary),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      tester.widget<Text>(find.text('색')).style?.color,
      YakriPalette.dark.textPrimary,
    );
  });

  test('항상 어두운 띠는 두 모드 모두 어둡다', () {
    // 라이트에서 면 대비로 강조되던 네이비 패널이다.
    // 다크에서 밝아지면 그 위의 흰 글자가 사라진다(2026-09-23 실제로 났던 버그).
    expect(_contrast(YakriPalette.light.onBand, YakriPalette.light.band), greaterThan(4.5));
    expect(_contrast(YakriPalette.dark.onBand, YakriPalette.dark.band), greaterThan(4.5));
    expect(_contrast(YakriPalette.light.onBandMuted, YakriPalette.light.band), greaterThan(4.5));
    expect(_contrast(YakriPalette.dark.onBandMuted, YakriPalette.dark.band), greaterThan(4.5));
  });

  test('띠는 다크에서 캔버스보다 밝아 떠 있는 판으로 읽힌다', () {
    final band = YakriPalette.dark.band.computeLuminance();
    final canvas = YakriPalette.dark.canvas.computeLuminance();
    expect(band, greaterThan(canvas));
  });

  test('글자 토큰과 면 토큰은 다크에서 서로 반대편에 있다', () {
    // textPrimary 를 면으로 쓰면 다크에서 거의 흰 패널이 된다. 실제로 5곳이 그랬다.
    final p = YakriPalette.dark;
    expect(p.textPrimary.computeLuminance(), greaterThan(0.5));
    expect(p.band.computeLuminance(), lessThan(0.2));
    expect(p.surface.computeLuminance(), lessThan(0.2));
    expect(p.canvas.computeLuminance(), lessThan(0.2));
  });
}
