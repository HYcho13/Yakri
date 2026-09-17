import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';

enum AuthMode { signIn, signUp }

enum AuthSubmissionState { idle, submitting, authenticated, verificationRequired }

class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository, this._agreementRepository);

  final AuthRepository _repository;
  final AgreementRepository _agreementRepository;

  AuthMode mode = AuthMode.signIn;
  AuthSubmissionState state = AuthSubmissionState.idle;
  String? errorMessage;
  String? emailError;
  String? passwordError;
  String? passwordConfirmationError;
  String? termsError;
  AuthResult? _pendingAgreementResult;

  bool get isSubmitting => state == AuthSubmissionState.submitting;
  bool get hasPendingAgreement => _pendingAgreementResult != null;

  void changeMode(AuthMode nextMode) {
    if (mode == nextMode || isSubmitting) return;
    mode = nextMode;
    _pendingAgreementResult = null;
    _clearMessages();
    notifyListeners();
  }

  Future<AuthResult?> submit({
    required String email,
    required String password,
    String passwordConfirmation = '',
    bool acceptedTerms = false,
  }) async {
    _clearMessages();
    if (!_validate(
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
      acceptedTerms: acceptedTerms,
    )) {
      notifyListeners();
      return null;
    }

    state = AuthSubmissionState.submitting;
    notifyListeners();
    try {
      final result =
          _pendingAgreementResult ??
          switch (mode) {
            AuthMode.signIn => await _repository.signIn(
              email: email.trim(),
              password: password,
            ),
            AuthMode.signUp => await _repository.signUp(
              email: email.trim(),
              password: password,
            ),
          };
      if (mode == AuthMode.signUp && result.outcome == AuthOutcome.authenticated) {
        _pendingAgreementResult = result;
        await _agreementRepository.acceptRequiredAgreements();
        _pendingAgreementResult = null;
      }
      state = result.outcome == AuthOutcome.authenticated
          ? AuthSubmissionState.authenticated
          : AuthSubmissionState.verificationRequired;
      notifyListeners();
      return result;
    } on AuthRepositoryException catch (error) {
      state = AuthSubmissionState.idle;
      errorMessage = error.message;
      notifyListeners();
      return null;
    } on AgreementRepositoryException catch (error) {
      state = AuthSubmissionState.idle;
      errorMessage = error.message;
      notifyListeners();
      return null;
    } catch (_) {
      state = AuthSubmissionState.idle;
      errorMessage = '요청을 완료하지 못했어요. 네트워크 연결을 확인해 주세요.';
      notifyListeners();
      return null;
    }
  }

  bool _validate({
    required String email,
    required String password,
    required String passwordConfirmation,
    required bool acceptedTerms,
  }) {
    final normalizedEmail = email.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalizedEmail)) {
      emailError = '올바른 이메일 주소를 입력해 주세요.';
    }
    if (password.length < 8) {
      passwordError = '비밀번호는 8자 이상이어야 해요.';
    }
    if (mode == AuthMode.signUp) {
      if (passwordConfirmation != password) {
        passwordConfirmationError = '비밀번호가 서로 달라요.';
      }
      if (!acceptedTerms) {
        termsError = '필수 약관에 동의해 주세요.';
      }
    }
    return emailError == null &&
        passwordError == null &&
        passwordConfirmationError == null &&
        termsError == null;
  }

  void _clearMessages() {
    errorMessage = null;
    emailError = null;
    passwordError = null;
    passwordConfirmationError = null;
    termsError = null;
    if (state != AuthSubmissionState.submitting) {
      state = AuthSubmissionState.idle;
    }
  }
}
