import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/required_agreements.dart';
import 'package:yakri_patient/ui/core/legal_documents.g.dart';

void main() {
  test('in-app legal documents match the versions required for consent', () {
    expect(legalTerms.version, RequiredAgreementVersions.serviceTerms);
    expect(legalPrivacy.version, RequiredAgreementVersions.privacyPolicy);
  });

  test('both current document versions satisfy the required agreements', () {
    final acceptances = [
      const AgreementAcceptance(
        document: AgreementDocument.serviceTerms,
        version: RequiredAgreementVersions.serviceTerms,
        isWithdrawn: false,
      ),
      const AgreementAcceptance(
        document: AgreementDocument.privacyPolicy,
        version: RequiredAgreementVersions.privacyPolicy,
        isWithdrawn: false,
      ),
    ];

    expect(RequiredAgreementVersions.areAccepted(acceptances), isTrue);
  });

  test('missing, old, or withdrawn agreement requires renewed consent', () {
    final acceptances = [
      const AgreementAcceptance(
        document: AgreementDocument.serviceTerms,
        version: '2026-01-01',
        isWithdrawn: false,
      ),
      const AgreementAcceptance(
        document: AgreementDocument.privacyPolicy,
        version: RequiredAgreementVersions.privacyPolicy,
        isWithdrawn: true,
      ),
    ];

    expect(RequiredAgreementVersions.areAccepted(acceptances), isFalse);
  });
}
