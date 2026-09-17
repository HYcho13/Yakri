import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';

class AgreementViewModel extends ChangeNotifier {
  AgreementViewModel(this._repository);

  final AgreementRepository _repository;

  bool isSubmitting = false;
  String? errorMessage;

  Future<bool> acceptRequiredAgreements() async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _repository.acceptRequiredAgreements();
      return true;
    } on AgreementRepositoryException catch (error) {
      errorMessage = error.message;
      return false;
    } catch (_) {
      errorMessage = '약관 동의를 저장하지 못했어요. 잠시 후 다시 시도해 주세요.';
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }
}
