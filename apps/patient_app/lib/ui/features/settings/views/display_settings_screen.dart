import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/domain/models/app_preferences.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/preferences/app_preferences_controller.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_mark.dart';

/// 설정 → 화면. 테마, 글자 크기, 움직임 줄이기를 바로 적용한다.
class DisplaySettingsScreen extends StatelessWidget {
  const DisplaySettingsScreen({super.key});

  Future<void> _save(BuildContext context, AppPreferences next) async {
    final controller = AppPreferencesScope.maybeOf(context);
    if (controller == null) return;
    try {
      await controller.update(next);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('설정을 저장하지 못했어요. 다시 시도해 주세요.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final controller = AppPreferencesScope.maybeOf(context);
    final prefs = controller?.preferences ?? const AppPreferences();
    final step = prefs.textSize;
    return Scaffold(
      key: const Key('display-settings-screen'),
      backgroundColor: palette.canvas,
      appBar: YakriAppBar(context: context, title: const Text('화면')),
      body: SafeArea(
        top: false,
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              YakriSectionCard(
                title: '테마',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        for (final (mode, label) in const [
                          (ThemeMode.system, '시스템 설정'),
                          (ThemeMode.light, '라이트'),
                          (ThemeMode.dark, '다크'),
                        ]) ...[
                          if (mode != ThemeMode.system) const SizedBox(width: 10),
                          Expanded(
                            child: _ThemeOption(
                              mode: mode,
                              label: label,
                              selected: prefs.themeMode == mode,
                              onTap: () => _save(context, prefs.copyWith(themeMode: mode)),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '시스템 설정은 기기의 라이트·다크 모드를 따라가요.',
                      style: TextStyle(color: palette.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              YakriSectionCard(
                title: '글자 크기',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Text('가', style: TextStyle(color: palette.textSecondary, fontSize: 13)),
                        Expanded(
                          child: Text(
                            step.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: palette.accent,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text('가', style: TextStyle(color: palette.textSecondary, fontSize: 20)),
                      ],
                    ),
                    Slider(
                      key: const Key('text-size-slider'),
                      value: step.index.toDouble(),
                      max: TextSizeStep.values.length - 1,
                      divisions: TextSizeStep.values.length - 1,
                      label: step.label,
                      semanticFormatterCallback: (value) =>
                          '글자 크기 ${TextSizeStep.values[value.round()].label}',
                      onChanged: (value) => _save(
                        context,
                        prefs.copyWith(textSize: TextSizeStep.values[value.round()]),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.surfaceMuted,
                        borderRadius: BorderRadius.circular(YakriRadius.md),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '타이레놀정 500mg',
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '은행동온누리약국 · 원처방약 확인됨',
                            style: TextStyle(color: palette.textSecondary, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '기기에서 설정한 큰 글씨와 함께 적용돼요.',
                      style: TextStyle(color: palette.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              YakriSectionCard(
                child: Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    key: const Key('reduce-motion-switch'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('움직임 줄이기', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('화면 전환·스플래시 애니메이션을 줄여요'),
                    value: prefs.reduceMotion,
                    onChanged: controller == null
                        ? null
                        : (value) => _save(context, prefs.copyWith(reduceMotion: value)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    const light = Color(0xFFF2F4F6), dark = Color(0xFF17171C);
    return Semantics(
      selected: selected,
      button: true,
      label: '테마 $label',
      child: Material(
        color: palette.surfaceMuted,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(YakriRadius.md),
          side: BorderSide(color: selected ? palette.accent : Colors.transparent, width: 2),
        ),
        child: InkWell(
          key: Key('theme-${mode.name}'),
          enableFeedback: false,
          borderRadius: BorderRadius.circular(YakriRadius.md),
          onTap: YakriButtonHaptics.tap(onTap),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
            child: Column(
              children: [
                ExcludeSemantics(
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: LinearGradient(
                        colors: switch (mode) {
                          ThemeMode.light => [light, light],
                          ThemeMode.dark => [dark, dark],
                          ThemeMode.system => [light, light, dark, dark],
                        },
                        stops: mode == ThemeMode.system ? const [0, .5, .5, 1] : null,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      switch (mode) {
                        ThemeMode.light => LucideIcons.sun,
                        ThemeMode.dark => LucideIcons.moon,
                        ThemeMode.system => LucideIcons.smartphone,
                      },
                      color: const Color(0xFF3182F6),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? palette.accent : palette.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
