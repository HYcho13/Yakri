import 'package:flutter/widgets.dart';
import 'package:yakri_patient/l10n/app_localizations.dart';
import 'package:yakri_patient/l10n/app_localizations_ko.dart';

extension YakriLocalization on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this) ?? AppLocalizationsKo();
}
