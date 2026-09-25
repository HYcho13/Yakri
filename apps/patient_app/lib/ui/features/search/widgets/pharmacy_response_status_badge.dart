import 'package:flutter/material.dart';
import 'package:yakri_patient/domain/models/pharmacy_response.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

/// 약국 응답 상태를 아이콘+배경칩+텍스트로 시각화한다.
///
/// 색상만으로 긍정/주의를 구분하지 않도록 아이콘과 텍스트를 항상 함께 표시한다
/// (색약 사용자 대응, docs/AI_HANDOFF.md "Gemini 결과" 접근성 TOP 5 참고).
class PharmacyResponseStatusBadge extends StatelessWidget {
  const PharmacyResponseStatusBadge({
    required this.status,
    required this.label,
    super.key,
  });

  final PharmacyResponseStatus status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final spec = _specFor(status, context.palette);
    return Semantics(
      label: '조제 상태: $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: spec.background,
          borderRadius: BorderRadius.circular(YakriRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(spec.icon, size: 15, color: spec.foreground),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: spec.foreground,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  _StatusBadgeSpec _specFor(
    PharmacyResponseStatus status,
    YakriPalette palette,
  ) => switch (status) {
    PharmacyResponseStatus.originalAvailable => _StatusBadgeSpec(
      icon: LucideIcons.circleCheck,
      foreground: palette.success,
      background: palette.success.withValues(alpha: 0.12),
    ),
    PharmacyResponseStatus.consultationAvailable => _StatusBadgeSpec(
      icon: LucideIcons.messagesSquare,
      foreground: palette.accent,
      background: palette.accent.withValues(alpha: 0.14),
    ),
    PharmacyResponseStatus.checkNeeded => _StatusBadgeSpec(
      icon: LucideIcons.info,
      foreground: palette.warning,
      background: palette.warning.withValues(alpha: 0.12),
    ),
  };
}

class _StatusBadgeSpec {
  const _StatusBadgeSpec({
    required this.icon,
    required this.foreground,
    required this.background,
  });

  final IconData icon;
  final Color foreground;
  final Color background;
}

/// "약국 직접 응답"임을 강조하는 출처 태그.
/// LEGAL_GUARDRAILS.md: 자동 재고 판정이 아니라 약국이 직접 확인해 응답했음을
/// 항상 함께 표시한다.
class PharmacySourceTag extends StatelessWidget {
  const PharmacySourceTag({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: context.palette.roadIvory,
        borderRadius: BorderRadius.circular(YakriRadius.pill),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.store, size: 13, color: context.palette.textSecondary),
          SizedBox(width: 4),
          Text(
            '약국 직접 응답',
            style: TextStyle(
              color: context.palette.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
