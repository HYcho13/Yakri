import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

/// 웹 소개 페이지(`intro.css`)의 편집 디자인 어휘를 앱에 옮긴 조각들.
///
/// 웹은 마케팅 지면이라 150px 제목과 실선만으로 구성해도 되지만, 앱은 과제를 수행하는
/// 도구다. 그래서 **어휘는 그대로 가져오되 조작 요소의 크기와 터치 영역은 유지**한다.
/// (제목 크기·머리말·얇은 구분선·민트 강조는 가져오고, 탭 대상은 버튼으로 남긴다.)
abstract final class YakriEditorial {
  /// 웹 `.introSectionMeta` 의 글자 규격.
  static const metaSize = 11.0;
  static const metaSpacing = 1.3;

  /// 웹 `.introHero h1` 을 모바일 크기로 줄인 값.
  static const titleSpacing = -0.05;
  static const titleHeight = 1.12;
}

/// 머리말과 카운터를 한 줄에 놓고 아래에 얇은 선을 긋는다.
///
/// 웹 `.introSectionMeta` + `.introHeroTop` 과 같은 구성이다.
class YakriSectionMeta extends StatelessWidget {
  const YakriSectionMeta({required this.label, this.counter, super.key});

  final String label;
  final String? counter;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      color: context.palette.textSecondary,
      fontSize: YakriEditorial.metaSize,
      fontWeight: FontWeight.w800,
      letterSpacing: YakriEditorial.metaSpacing,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(label, style: style)),
            if (counter != null) Text(counter!, style: style),
          ],
        ),
        const SizedBox(height: 12),
        Divider(height: 1, thickness: 1, color: context.palette.border),
      ],
    );
  }
}

/// 민트로 강조한 한 구절을 포함하는 편집형 제목.
///
/// 웹 `.introExperience em` 과 같은 역할이다. 기울이지 않고 색만 바꾼다
/// (한글에는 이탤릭 전통이 없다).
class YakriEditorialTitle extends StatelessWidget {
  const YakriEditorialTitle({
    required this.parts,
    this.fontSize = 34,
    super.key,
  });

  /// `(글자, 강조 여부)` 의 나열.
  final List<(String, bool)> parts;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      color: context.palette.textPrimary,
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      height: YakriEditorial.titleHeight,
      letterSpacing: fontSize * YakriEditorial.titleSpacing,
    );
    return Text.rich(
      TextSpan(
        children: [
          for (final (text, accent) in parts)
            TextSpan(
              text: text,
              style: accent ? base.copyWith(color: context.palette.accent) : base,
            ),
        ],
      ),
    );
  }
}

/// 번호 또는 아이콘이 붙고 아래에 얇은 선이 오는 목록 한 줄.
///
/// 웹 `.introProblemItem` 과 같은 구성이되, 탭할 수 있을 때는 최소 56dp 높이를
/// 확보해 손가락으로 누를 수 있게 한다.
class YakriListRow extends StatelessWidget {
  const YakriListRow({
    required this.title,
    super.key,
    this.leadingNumber,
    this.leadingIcon,
    this.description,
    this.trailing,
    this.onTap,
    this.showDivider = true,
  });

  final String title;
  final String? leadingNumber;
  final IconData? leadingIcon;
  final String? description;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 36,
            child: leadingNumber != null
                ? Text(
                    leadingNumber!,
                    style: TextStyle(
                      color: palette.accent,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : Icon(leadingIcon, size: 22, color: palette.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                  ),
                ),
                if (description != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    description!,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onTap == null)
          row
        else
          InkWell(
            enableFeedback: false,
            onTap: YakriButtonHaptics.tap(onTap),
            // 얇은 선 디자인이라도 손가락이 닿는 영역은 넉넉해야 한다.
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: row,
            ),
          ),
        if (showDivider) Divider(height: 1, thickness: 1, color: palette.border),
      ],
    );
  }
}
