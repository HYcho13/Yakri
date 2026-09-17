class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.emailConfirmed,
  });

  final String id;
  final String email;
  final bool emailConfirmed;
}

enum AuthOutcome { authenticated, emailVerificationRequired }

class AuthResult {
  const AuthResult({required this.outcome, required this.user});

  final AuthOutcome outcome;
  final AuthUser user;
}
