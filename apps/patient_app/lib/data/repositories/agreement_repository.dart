abstract interface class AgreementRepository {
  Future<bool> hasAcceptedRequiredAgreements();

  Future<void> acceptRequiredAgreements();
}

class AgreementRepositoryException implements Exception {
  const AgreementRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
