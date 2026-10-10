import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

/// Adds whitespace only; never summarizes, removes, or reorders medical text.
String formatMedicineInformation(String source) {
  final output = StringBuffer();
  var depth = 0;
  var lineLength = 0;
  for (var i = 0; i < source.length; i++) {
    final character = source[i];
    output.write(character);
    lineLength++;
    if ('(（[【'.contains(character)) depth++;
    if (')）]】'.contains(character) && depth > 0) depth--;
    if (character == '\n') lineLength = 0;
    final nextIsSpace = i + 1 < source.length && source[i + 1] == ' ';
    final sentenceEnd =
        character == '.' && i > 0 && RegExp(r'[가-힣]').hasMatch(source[i - 1]) && nextIsSpace;
    if (depth == 0 && sentenceEnd) {
      output.write('\n\n');
      i++;
      lineLength = 0;
    } else if (depth == 0 && character == ',' && nextIsSpace && lineLength >= 90) {
      // A continuation line, not an independent bullet or medical assertion.
      output.write('\n');
      i++;
      lineLength = 0;
    }
  }
  return output.toString();
}

class MedicineInformationSection extends StatelessWidget {
  const MedicineInformationSection({required this.title, required this.text, super.key});
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              switch (title) {
                '상호작용' => Icons.compare_arrows_rounded,
                '부작용' => Icons.info_outline_rounded,
                '효능' => Icons.article_outlined,
                _ => Icons.shield_outlined,
              },
              size: 20,
              color: palette.accent,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: YakriRadius.lgAll,
            border: Border.all(color: palette.border),
          ),
          child: SelectableText(
            text.trim().isEmpty
                ? '원천 데이터에 정보가 없습니다. 안전하다는 의미는 아닙니다.'
                : formatMedicineInformation(text),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: palette.textPrimary,
              height: 1.8,
            ),
          ),
        ),
      ],
    );
  }
}
