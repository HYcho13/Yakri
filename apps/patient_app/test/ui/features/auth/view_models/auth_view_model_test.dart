import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/features/auth/view_models/auth_view_model.dart';

import '../../../../support/fakes.dart';

void main() {
  group('AuthViewModel', () {
    test('rejects invalid sign-up fields before calling the repository', () async {
      final repository = FakeAuthRepository();
      addTearDown(repository.dispose);
      final viewModel = AuthViewModel(repository)..changeMode(AuthMode.signUp);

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
      addTearDown(repository.dispose);
      final viewModel = AuthViewModel(repository)..changeMode(AuthMode.signUp);

      final result = await viewModel.submit(
        email: 'daoul@example.com',
        password: 'safe-password',
        passwordConfirmation: 'safe-password',
        acceptedTerms: true,
      );

      expect(result, isNotNull);
      expect(viewModel.state, AuthSubmissionState.verificationRequired);
      expect(repository.currentUser, isNull);
    });
  });
}
