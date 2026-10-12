import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakri_patient/data/repositories/onboarding_repository.dart';

class SharedPreferencesOnboardingRepository implements OnboardingRepository {
  SharedPreferencesOnboardingRepository({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  // A new receipt is required; the old tutorial-only boolean is not consent.
  static const receiptKey = 'yakri.onboarding.v2.consent';
  static const termsVersion = '2026-09-17';
  static const privacyVersion = '2026-09-25';
  final SharedPreferencesAsync _preferences;

  @override
  Future<bool> isCompleted() async {
    try {
      final raw = await _preferences.getString(receiptKey);
      if (raw == null) return false;
      final receipt = jsonDecode(raw) as Map<String, dynamic>;
      return receipt['terms_version'] == termsVersion &&
          receipt['privacy_version'] == privacyVersion &&
          const [
            'handwritten_ephemeral',
            'accessible_confirmation',
            'notice_confirmation',
          ].contains(receipt['method']) &&
          DateTime.tryParse(receipt['accepted_at'] as String? ?? '') != null;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> markCompleted({required OnboardingConsent consent}) async {
    if (consent.termsVersion != termsVersion ||
        consent.privacyVersion != privacyVersion ||
        !const [
          'handwritten_ephemeral',
          'accessible_confirmation',
          'notice_confirmation',
        ].contains(consent.method)) {
      throw ArgumentError('Consent document version or method mismatch');
    }
    await _preferences.setString(receiptKey, jsonEncode(consent.toJson()));
  }
}
