enum AgreementDocument {
  serviceTerms('service_terms'),
  privacyPolicy('privacy_policy');

  const AgreementDocument(this.databaseValue);

  final String databaseValue;

  static AgreementDocument? fromDatabaseValue(String value) {
    for (final document in values) {
      if (document.databaseValue == value) return document;
    }
    return null;
  }
}

class AgreementAcceptance {
  const AgreementAcceptance({
    required this.document,
    required this.version,
    required this.isWithdrawn,
    this.agreedAt,
    this.withdrawnAt,
  });

  final AgreementDocument document;
  final String version;
  final bool isWithdrawn;
  final DateTime? agreedAt;
  final DateTime? withdrawnAt;
}

abstract final class RequiredAgreementVersions {
  static const serviceTerms = '2026-09-17';
  static const privacyPolicy = '2026-09-25';

  static const values = <AgreementDocument, String>{
    AgreementDocument.serviceTerms: serviceTerms,
    AgreementDocument.privacyPolicy: privacyPolicy,
  };

  static bool areAccepted(Iterable<AgreementAcceptance> acceptances) {
    final activeVersions = <String>{
      for (final acceptance in acceptances)
        if (!acceptance.isWithdrawn) '${acceptance.document.databaseValue}:${acceptance.version}',
    };

    return values.entries.every(
      (entry) => activeVersions.contains(
        '${entry.key.databaseValue}:${entry.value}',
      ),
    );
  }
}
