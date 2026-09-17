import 'dart:async';

import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/onboarding_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({bool signedIn = false, this.verificationRequired = false})
    : _currentUser = signedIn ? testUser : null;

  static const testUser = AuthUser(
    id: 'user-1',
    email: 'daoul@example.com',
    emailConfirmed: true,
  );

  final bool verificationRequired;
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;

  @override
  Stream<AuthUser?> get authStateChanges => _controller.stream;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  bool get isConfigured => true;

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    _currentUser = AuthUser(
      id: testUser.id,
      email: email,
      emailConfirmed: true,
    );
    _controller.add(_currentUser);
    return AuthResult(
      outcome: AuthOutcome.authenticated,
      user: _currentUser!,
    );
  }

  @override
  Future<AuthResult> signUp({
    required String email,
    required String password,
  }) async {
    final user = AuthUser(
      id: testUser.id,
      email: email,
      emailConfirmed: !verificationRequired,
    );
    if (!verificationRequired) {
      _currentUser = user;
      _controller.add(user);
    }
    return AuthResult(
      outcome: verificationRequired
          ? AuthOutcome.emailVerificationRequired
          : AuthOutcome.authenticated,
      user: user,
    );
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}

class FakeOnboardingRepository implements OnboardingRepository {
  FakeOnboardingRepository({this.completed = true});

  bool completed;

  @override
  Future<bool> isCompleted() async => completed;

  @override
  Future<void> markCompleted() async {
    completed = true;
  }
}
