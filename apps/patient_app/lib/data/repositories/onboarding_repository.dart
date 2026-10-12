/// Device-level consent receipt; separate from authenticated account consent.
class OnboardingConsent {
  const OnboardingConsent({
    required this.termsVersion,
    required this.privacyVersion,
    required this.acceptedAt,
    this.method = 'handwritten_ephemeral',
  });
  final String termsVersion;
  final String privacyVersion;
  final DateTime acceptedAt;
  final String method;
  Map<String, Object> toJson() => {
    'terms_version': termsVersion,
    'privacy_version': privacyVersion,
    'accepted_at': acceptedAt.toUtc().toIso8601String(),
    'method': method,
  };
}

abstract interface class OnboardingRepository {
  Future<bool> isCompleted();
  Future<void> markCompleted({required OnboardingConsent consent});
}
