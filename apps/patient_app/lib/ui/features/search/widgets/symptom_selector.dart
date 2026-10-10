import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/domain/models/symptom_medicine.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';

/// Category navigation and explicit efficacy keywords, both horizontally scrollable.
class SymptomSelector extends StatefulWidget {
  const SymptomSelector({
    required this.onSelected,
    this.selected,
    this.onCategoryChanged,
    super.key,
  });
  final SymptomKeyword? selected;
  final ValueChanged<SymptomKeyword> onSelected;
  final VoidCallback? onCategoryChanged;
  @override
  State<SymptomSelector> createState() => _SymptomSelectorState();
}

class _SymptomSelectorState extends State<SymptomSelector> {
  SymptomCategory? _category;
  @override
  void initState() {
    super.initState();
    _category = widget.selected?.category;
  }

  @override
  void didUpdateWidget(SymptomSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != null && widget.selected != oldWidget.selected) {
      _category = widget.selected!.category;
    }
  }

  Widget _row(List<Widget> children, {Key? key}) => SingleChildScrollView(
    key: key,
    scrollDirection: Axis.horizontal,
    child: Row(
      children: children
          .map((child) => Padding(padding: const EdgeInsets.only(right: 8), child: child))
          .toList(),
    ),
  );
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _row([
        for (final category in SymptomCategory.values)
          Semantics(
            selected: _category == category,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: _category == category
                    ? context.palette.accent
                    : context.palette.textSecondary,
                shape: const RoundedRectangleBorder(),
                minimumSize: const Size(48, 48),
              ),
              onPressed: YakriButtonHaptics.tap(() {
                if (_category == category) return;
                setState(() => _category = category);
                widget.onCategoryChanged?.call();
              }),
              child: Container(
                padding: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: _category == category ? context.palette.accent : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  category.label,
                  style: TextStyle(
                    fontWeight: _category == category ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
      ]),
      AnimatedSize(
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : YakriMotion.normal,
        alignment: Alignment.topLeft,
        child: _category == null
            ? const SizedBox.shrink()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),
                  Text(
                    '${_category!.label}에서 증상을 선택하세요',
                    style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  _row([
                    for (final symptom in _category!.symptoms)
                      ChoiceChip(
                        label: Text(symptom.label),
                        selected: widget.selected == symptom,
                        onSelected: YakriButtonHaptics.selection((_) => widget.onSelected(symptom)),
                      ),
                  ], key: ValueKey(_category)),
                ],
              ),
      ),
    ],
  );
}
