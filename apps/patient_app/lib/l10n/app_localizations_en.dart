// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'YakRi';

  @override
  String get settings => 'Settings';

  @override
  String get appLanguage => 'App language';

  @override
  String get languageSystem => 'Follow device settings';

  @override
  String get languageKo => '한국어';

  @override
  String get languageEn => 'English';

  @override
  String get languageDescription => 'Choose the app language. Your choice is saved for next time.';

  @override
  String get languageScope =>
      'Medicine names and official documents remain in their original language. Some screens are currently available in Korean only.';

  @override
  String get languageSaveFailed => 'Could not save your language. Please try again.';

  @override
  String get settingsDescription => 'Manage your account and app preferences.';

  @override
  String get myAccount => 'My account';

  @override
  String get login => 'Sign in';

  @override
  String get appUsage => 'App preferences';

  @override
  String get locationPermission => 'Location permission';

  @override
  String get locationPermissionHint => 'Change location permission in device settings';

  @override
  String get consentHistory => 'Consent history / withdrawal';

  @override
  String get consentError => 'Could not load consent status';

  @override
  String get consentAccepted => 'Consent given';

  @override
  String get consentPending => 'Consent not given';

  @override
  String get policies => 'Information and policies';

  @override
  String get terms => 'Terms of service';

  @override
  String get privacy => 'Privacy policy';

  @override
  String get privacyPrinciples => 'Privacy principles';

  @override
  String get privacyHint => 'Collection, use and retention';

  @override
  String get serviceBoundaries => 'What this app does not do';

  @override
  String get serviceScopeHint => 'View service scope';

  @override
  String get dataManagement => 'Data management';

  @override
  String get deleteAllData => 'Delete all my data';

  @override
  String get deleteAllHint => 'Permanently delete your account and saved data';

  @override
  String get medicalBoundary =>
      'YakRi does not recommend medicines or confirm dispensing availability. The pharmacist makes the final decision.';

  @override
  String get greeting => 'Hello';

  @override
  String get homeEyebrow => 'When you need it, quickly';

  @override
  String get homeTitle => 'Looking for a\nmedicine today?';

  @override
  String get searchByName => 'Find by medicine name';

  @override
  String get searchByNameHint => 'Enter a name to check medicine information';

  @override
  String get searchPrescription => 'Find from a prescription or medicine bag photo';

  @override
  String get nearbyPharmacies => 'Find nearby pharmacies';

  @override
  String get myActivity => 'My activity';

  @override
  String get shortcuts => 'Shortcuts';

  @override
  String get savedMedicines => 'My medicines';

  @override
  String get savedMedicinesHint => 'Saved medicines';

  @override
  String get inquiryHistory => 'Inquiry history';

  @override
  String get inquiryHistoryHint => 'Check pharmacy responses';

  @override
  String get homeTab => 'Home';

  @override
  String get searchTab => 'Search';

  @override
  String get historyTab => 'History';

  @override
  String get splashTagline => 'Connecting you to medicine';

  @override
  String greetingNamed(String name) {
    return 'Hello, $name';
  }
}
