import 'package:yakri_patient/domain/models/required_agreements.dart';

abstract interface class AgreementRepository {
  Future<bool> hasAcceptedRequiredAgreements();

  Future<void> acceptRequiredAgreements();

  Future<List<AgreementAcceptance>> fetchAgreementHistory();

  Future<void> withdrawRequiredAgreements();
}

class AgreementRepositoryException implements Exception {
  const AgreementRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
