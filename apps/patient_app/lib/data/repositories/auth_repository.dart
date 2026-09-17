import 'package:yakri_patient/domain/models/auth_user.dart';

abstract interface class AuthRepository {
  bool get isConfigured;

  AuthUser? get currentUser;

  Stream<AuthUser?> get authStateChanges;

  Future<AuthResult> signIn({required String email, required String password});

  Future<AuthResult> signUp({required String email, required String password});

  Future<void> signOut();
}

class AuthRepositoryException implements Exception {
  const AuthRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
