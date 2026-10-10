import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/domain/models/required_agreements.dart';

class UnavailableAgreementRepository implements AgreementRepository {
  const UnavailableAgreementRepository();

  @override
  Future<void> acceptRequiredAgreements() {
    throw const AgreementRepositoryException(
      '현재 빌드는 약관 저장 서버가 설정되지 않았어요.',
    );
  }

  @override
  Future<bool> hasAcceptedRequiredAgreements() async => false;

  @override
  Future<List<AgreementAcceptance>> fetchAgreementHistory() async => const [];

  @override
  Future<void> withdrawRequiredAgreements() {
    throw const AgreementRepositoryException('현재 빌드는 약관 저장 서버가 설정되지 않았어요.');
  }
}
