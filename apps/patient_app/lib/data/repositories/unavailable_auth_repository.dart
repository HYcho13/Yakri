import 'dart:async';

import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';

class UnavailableAuthRepository implements AuthRepository {
  const UnavailableAuthRepository();

  static const _message = '인증 서버가 연결되지 않았어요. 실행 설정에 Supabase URL과 publishable key를 추가해 주세요.';

  @override
  Stream<AuthUser?> get authStateChanges => const Stream<AuthUser?>.empty();

  @override
  AuthUser? get currentUser => null;

  @override
  bool get isConfigured => false;

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async => throw const AuthRepositoryException(_message);

  @override
  Future<AuthResult> signUp({
    required String email,
    required String password,
  }) async => throw const AuthRepositoryException(_message);

  @override
  Future<void> signOut() async {}
}
