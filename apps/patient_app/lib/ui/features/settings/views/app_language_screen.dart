import 'package:flutter/material.dart';
import 'package:yakri_patient/domain/models/app_language.dart';
import 'package:yakri_patient/ui/core/localization/app_language_controller.dart';
import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';

class AppLanguageScreen extends StatefulWidget {
  const AppLanguageScreen({required this.controller, super.key});
  final AppLanguageController controller;
  @override
  State<AppLanguageScreen> createState() => _AppLanguageScreenState();
}

class _AppLanguageScreenState extends State<AppLanguageScreen> {
  bool _failed = false;
  Future<void> _select(AppLanguage language) async {
    setState(() => _failed = false);
    try {
      await widget.controller.select(language);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) => Scaffold(
      appBar: YakriAppBar(context: context, title: Text(context.l10n.appLanguage)),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            children: [
              Text(context.l10n.appLanguage, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              Text(context.l10n.languageDescription),
              const SizedBox(height: 24),
              for (final language in AppLanguage.values)
                Card(
                  child: ListTile(
                    key: ValueKey('language-${language.name}'),
                    selected: widget.controller.language == language,
                    title: Text(switch (language) {
                      AppLanguage.system => context.l10n.languageSystem,
                      AppLanguage.korean => context.l10n.languageKo,
                      AppLanguage.english => context.l10n.languageEn,
                    }),
                    trailing: widget.controller.saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            widget.controller.language == language
                                ? Icons.check_circle_outline
                                : Icons.circle_outlined,
                          ),
                    onTap: widget.controller.saving
                        ? null
                        : YakriButtonHaptics.tap(() => _select(language)),
                  ),
                ),
              const SizedBox(height: 20),
              Text(context.l10n.languageScope),
              if (_failed) ...[
                const SizedBox(height: 16),
                Text(
                  context.l10n.languageSaveFailed,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
