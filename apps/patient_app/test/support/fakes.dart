import 'dart:async';

import 'package:yakri_patient/data/repositories/account_deletion_repository.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/onboarding_repository.dart';
import 'package:yakri_patient/data/repositories/profile_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/domain/models/required_agreements.dart';

class FakeMedicineCatalogRepository implements MedicineCatalogRepository {
  FakeMedicineCatalogRepository({
    this.results = const [],
    this.error,
    this.configured = true,
  });

  List<MedicineCatalogItem> results;
  MedicineCatalogRepositoryException? error;
  final bool configured;
  int searchCount = 0;

  @override
  bool get isConfigured => configured;

  @override
  Future<List<MedicineCatalogItem>> search(
    String query, {
    int limit = 20,
  }) async {
    searchCount += 1;
    if (error case final searchError?) throw searchError;
    return results;
  }
}

class FakeAuthRepository implements AuthRepository, AccountDeletionRepository, ProfileRepository {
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
  int deleteAccountCount = 0;
  String? deletedWithPassword;
  String displayName = '';
  AccountDeletionException? deletionError;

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

  @override
  Future<void> deleteCurrentAccount({required String password}) async {
    if (deletionError case final error?) throw error;
    deleteAccountCount += 1;
    deletedWithPassword = password;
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

  @override
  Future<String> fetchDisplayName() async => displayName;

  @override
  Future<void> updateDisplayName(String name) async {
    displayName = name.trim();
  }
}

class FakeOnboardingRepository implements OnboardingRepository {
  FakeOnboardingRepository({this.completed = true});

  bool completed;

  @override
  Future<bool> isCompleted() async => completed;

  @override
  Future<void> markCompleted({required OnboardingConsent consent}) async {
    completed = true;
  }
}

class FakeAgreementRepository implements AgreementRepository {
  FakeAgreementRepository({
    this.accepted = true,
    this.remainingAcceptanceFailures = 0,
    this.checkDelay = Duration.zero,
  });

  bool accepted;
  int remainingAcceptanceFailures;
  int acceptanceCount = 0;
  int withdrawalCount = 0;

  /// 실제 네트워크 호출처럼 여러 프레임에 걸친 지연을 재현한다(기본값은 지연 없음).
  /// 이 지연이 있어야 연속 탭 사이의 실제 경쟁 상태를 테스트로 재현할 수 있다.
  final Duration checkDelay;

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
  Future<bool> hasAcceptedRequiredAgreements() async {
    if (checkDelay > Duration.zero) await Future<void>.delayed(checkDelay);
    return accepted;
  }

  @override
  Future<List<AgreementAcceptance>> fetchAgreementHistory() async => [
    for (final entry in RequiredAgreementVersions.values.entries)
      AgreementAcceptance(
        document: entry.key,
        version: entry.value,
        isWithdrawn: !accepted,
        agreedAt: DateTime.utc(2026, 9, 25),
        withdrawnAt: accepted ? null : DateTime.utc(2026, 9, 26),
      ),
  ];

  @override
  Future<void> withdrawRequiredAgreements() async {
    accepted = false;
    withdrawalCount += 1;
  }
}
