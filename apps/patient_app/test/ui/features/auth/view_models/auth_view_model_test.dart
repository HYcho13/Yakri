import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';
import 'package:yakri_patient/ui/features/auth/view_models/auth_view_model.dart';

import '../../../../support/fakes.dart';

void main() {
  group('AuthViewModel', () {
    test('rejects invalid sign-up fields before calling the repository', () async {
      final repository = FakeAuthRepository();
      final agreementRepository = FakeAgreementRepository();
      addTearDown(repository.dispose);
      final viewModel = AuthViewModel(repository, agreementRepository)..changeMode(AuthMode.signUp);

      final result = await viewModel.submit(
        email: 'not-an-email',
        password: 'short',
        passwordConfirmation: 'different',
        acceptedTerms: false,
      );

      expect(result, isNull);
      expect(viewModel.emailError, isNotNull);
      expect(viewModel.passwordError, isNotNull);
      expect(viewModel.passwordConfirmationError, isNotNull);
      expect(viewModel.termsError, isNotNull);
    });

    test('reports email verification when sign-up returns no session', () async {
      final repository = FakeAuthRepository(verificationRequired: true);
      final agreementRepository = FakeAgreementRepository(accepted: false);
      addTearDown(repository.dispose);
      final viewModel = AuthViewModel(repository, agreementRepository)..changeMode(AuthMode.signUp);

      final result = await viewModel.submit(
        email: 'daoul@example.com',
        password: 'safe-password',
        passwordConfirmation: 'safe-password',
        acceptedTerms: true,
      );

      expect(result, isNotNull);
      expect(viewModel.state, AuthSubmissionState.verificationRequired);
      expect(repository.currentUser, isNull);
      expect(agreementRepository.acceptanceCount, 0);
    });

    test('stores required agreements when sign-up creates a session', () async {
      final repository = FakeAuthRepository();
      final agreementRepository = FakeAgreementRepository(accepted: false);
      addTearDown(repository.dispose);
      final viewModel = AuthViewModel(repository, agreementRepository)..changeMode(AuthMode.signUp);

      final result = await viewModel.submit(
        email: 'daoul@example.com',
        password: 'safe-password',
        passwordConfirmation: 'safe-password',
        acceptedTerms: true,
      );

      expect(result?.outcome, AuthOutcome.authenticated);
      expect(agreementRepository.acceptanceCount, 1);
      expect(viewModel.state, AuthSubmissionState.authenticated);
    });

    test('retries only agreement persistence after successful sign-up', () async {
      final repository = FakeAuthRepository();
      final agreementRepository = FakeAgreementRepository(
        accepted: false,
        remainingAcceptanceFailures: 1,
      );
      addTearDown(repository.dispose);
      final viewModel = AuthViewModel(repository, agreementRepository)..changeMode(AuthMode.signUp);

      final firstResult = await viewModel.submit(
        email: 'daoul@example.com',
        password: 'safe-password',
        passwordConfirmation: 'safe-password',
        acceptedTerms: true,
      );
      final retryResult = await viewModel.submit(
        email: 'daoul@example.com',
        password: 'safe-password',
        passwordConfirmation: 'safe-password',
        acceptedTerms: true,
      );

      expect(firstResult, isNull);
      expect(retryResult?.outcome, AuthOutcome.authenticated);
      expect(repository.signUpCount, 1);
      expect(agreementRepository.acceptanceCount, 1);
    });
  });
}
