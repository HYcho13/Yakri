import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';

enum AgreementAccessStatus { accepted, required, unavailable }

class InquiryAccessViewModel {
  InquiryAccessViewModel(this._authRepository, this._agreementRepository);

  final AuthRepository _authRepository;
  final AgreementRepository _agreementRepository;

  String? errorMessage;

  bool get requiresAuthentication => _authRepository.currentUser == null;

  Future<AgreementAccessStatus> checkAgreementAccess() async {
    errorMessage = null;
    try {
      final accepted = await _agreementRepository.hasAcceptedRequiredAgreements();
      return accepted ? AgreementAccessStatus.accepted : AgreementAccessStatus.required;
    } on AgreementRepositoryException catch (error) {
      errorMessage = error.message;
      return AgreementAccessStatus.unavailable;
    } catch (_) {
      errorMessage = '약관 동의 상태를 확인하지 못했어요. 다시 시도해 주세요.';
      return AgreementAccessStatus.unavailable;
    }
  }
}
