import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

/// Manual per-medicine choices. Selecting a choice never sends a response.
class StaffResponseChoices extends StatelessWidget {
  const StaffResponseChoices({
    super.key,
    required this.inquiryId,
    required this.index,
    required this.selected,
    required this.disabled,
    required this.onSelect,
  });

  final String inquiryId;
  final int index;
  final String? selected;
  final bool disabled;
  final ValueChanged<String> onSelect;

  static const options = [
    (value: 'available', title: '보유 확인', caption: '원처방약', label: '원처방약 보유 응답'),
    (value: 'unavailable', title: '미보유', caption: '해당 약품 없음', label: '보유하지 않음 응답'),
    (value: 'consultation_possible', title: '상담 가능', caption: '후보 약사 상담', label: '후보 약사 상담 가능'),
    (value: 'checking', title: '확인 필요', caption: '추가 확인 후 안내', label: '확인 필요'),
  ];

  static bool supports(String? value) => options.any((option) => option.value == value);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final twoColumns =
          constraints.maxWidth >= 240 && MediaQuery.textScalerOf(context).scale(16) <= 21;
      final width = twoColumns ? (constraints.maxWidth - 8) / 2 : constraints.maxWidth;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in options)
            SizedBox(
              width: width,
              child: Semantics(
                key: ValueKey('staff-response-$inquiryId-$index-${option.value}'),
                selected: selected == option.value,
                inMutuallyExclusiveGroup: true,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 64),
                    textStyle: Theme.of(context).textTheme.labelLarge,
                    padding: const EdgeInsets.all(12),
                    backgroundColor: selected == option.value
                        ? context.palette.mintSoft
                        : context.palette.surface,
                    foregroundColor: selected == option.value
                        ? context.palette.accent
                        : context.palette.textPrimary,
                    shape: RoundedRectangleBorder(borderRadius: YakriRadius.mdAll),
                    side: BorderSide(
                      color: selected == option.value
                          ? context.palette.accent
                          : context.palette.border,
                      width: selected == option.value ? 2 : 1,
                    ),
                  ),
                  onPressed: disabled ? null : () => onSelect(option.value),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          selected == option.value
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(switch (option.value) {
                              'available' => context.l10n.staffChoiceAvailable,
                              'unavailable' => context.l10n.staffChoiceUnavailable,
                              'consultation_possible' => context.l10n.staffChoiceConsult,
                              _ => context.l10n.staffChoiceCheck,
                            }, style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(
                              switch (option.value) {
                                'available' => context.l10n.staffChoiceOriginal,
                                'unavailable' => context.l10n.staffChoiceNone,
                                'consultation_possible' => context.l10n.staffChoiceConsultHint,
                                _ => context.l10n.staffChoiceCheckHint,
                              },
                              style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
