import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yakri_patient/data/repositories/onboarding_repository.dart';
import 'package:yakri_patient/data/repositories/shared_preferences_onboarding_repository.dart';
import 'package:yakri_patient/ui/core/legal_documents.g.dart';

// Mutable test double for deterministic storage-failure injection.
// ignore: must_be_immutable
class _MemoryPreferences implements SharedPreferencesAsync {
  final data = <String, Object>{};
  bool failWrite = false;
  @override
  Future<String?> getString(String key) async => data[key] as String?;
  @override
  Future<void> setString(String key, String value) async {
    if (failWrite) throw StateError('Test storage failure');
    data[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'current consent receipt restores after a new repository instance without signature data',
    () async {
      final preferences = _MemoryPreferences();
      final repo = SharedPreferencesOnboardingRepository(preferences: preferences);
      expect(await repo.isCompleted(), isFalse);
      await repo.markCompleted(
        consent: OnboardingConsent(
          termsVersion: legalTerms.version,
          privacyVersion: legalPrivacy.version,
          acceptedAt: DateTime.utc(2026, 10, 12),
        ),
      );
      expect(
        await SharedPreferencesOnboardingRepository(preferences: preferences).isCompleted(),
        isTrue,
      );
      final stored = jsonDecode(preferences.data.values.single as String) as Map<String, dynamic>;
      expect(stored.keys.toSet(), {'terms_version', 'privacy_version', 'accepted_at', 'method'});
      expect(stored['accepted_at'], '2026-10-12T00:00:00.000Z');
    },
  );
  test(
    'old tutorial completion, corrupt receipts and outdated versions do not bypass consent',
    () async {
      final preferences = _MemoryPreferences()..data['yakri.onboarding.v1.completed'] = true;
      final repo = SharedPreferencesOnboardingRepository(preferences: preferences);
      expect(await repo.isCompleted(), isFalse);
      for (final raw in ['invalid', '[]', '{}', '{"terms_version":"old"}']) {
        preferences.data[SharedPreferencesOnboardingRepository.receiptKey] = raw;
        expect(await repo.isCompleted(), isFalse);
      }
    },
  );
  test('failed writes and wrong document versions cannot mark consent complete', () async {
    final preferences = _MemoryPreferences()..failWrite = true;
    final repo = SharedPreferencesOnboardingRepository(preferences: preferences);
    final current = OnboardingConsent(
      termsVersion: legalTerms.version,
      privacyVersion: legalPrivacy.version,
      acceptedAt: DateTime.now(),
    );
    await expectLater(repo.markCompleted(consent: current), throwsStateError);
    expect(await repo.isCompleted(), isFalse);
    preferences.failWrite = false;
    await expectLater(
      repo.markCompleted(
        consent: OnboardingConsent(
          termsVersion: 'old',
          privacyVersion: legalPrivacy.version,
          acceptedAt: DateTime.now(),
        ),
      ),
      throwsArgumentError,
    );
    expect(await repo.isCompleted(), isFalse);
  });
}
