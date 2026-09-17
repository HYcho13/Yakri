import 'dart:async';

import 'package:yakri_patient/data/repositories/agreement_repository.dart';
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
  int signUpCount = 0;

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
    signUpCount += 1;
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

  void confirmEmail({String email = 'daoul@example.com'}) {
    _currentUser = AuthUser(
      id: testUser.id,
      email: email,
      emailConfirmed: true,
    );
    _controller.add(_currentUser);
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

class FakeAgreementRepository implements AgreementRepository {
  FakeAgreementRepository({
    this.accepted = true,
    this.remainingAcceptanceFailures = 0,
  });

  bool accepted;
  int remainingAcceptanceFailures;
  int acceptanceCount = 0;

  @override
  Future<void> acceptRequiredAgreements() async {
    if (remainingAcceptanceFailures > 0) {
      remainingAcceptanceFailures -= 1;
      throw const AgreementRepositoryException('동의 기록 저장 실패');
    }
    accepted = true;
    acceptanceCount += 1;
  }

  @override
  Future<bool> hasAcceptedRequiredAgreements() async => accepted;
}
