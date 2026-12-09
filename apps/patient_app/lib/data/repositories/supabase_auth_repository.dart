import 'package:yakri_patient/data/services/patient_inquiry_live_activity.dart';

import 'dart:async';

import 'package:yakri_patient/data/services/staff_live_activity/staff_live_activity_owner_guard.dart';
import 'package:yakri_patient/data/services/staff_live_activity/staff_live_activity_service.dart';
import 'package:yakri_patient/data/services/staff_push/push_logout_cleanup.dart';
import 'package:yakri_patient/data/services/staff_push/staff_push_registry.dart';
import 'package:yakri_patient/data/services/pending_demo_requests.dart';
import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supabase;
import 'package:yakri_patient/data/repositories/account_deletion_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/profile_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';

class SupabaseAuthRepository
    implements AuthRepository, AccountDeletionRepository, ProfileRepository, StaffAccountProvider {
  SupabaseAuthRepository(
    this._client, {
    this.emailRedirectTo = defaultEmailRedirectTo,
  }) {
    // Registration is not activated here; the shared manager only listens for
    // account changes so an earlier explicit opt-in can be revoked on logout.
    staffPushManagerFor(_client);
    final live = const StaffLiveActivityService();
    final ownerGuard = StaffLiveActivityOwnerGuard(
      live,
      initialOwner: _client.auth.currentUser?.id,
    );
    // A cold restart may have retained a display from a previous account.
    unawaited(live.stop());
    _client.auth.onAuthStateChange.listen(
      (state) => ownerGuard.onAuthChanged(state.session?.user.id),
    );
  }

  static const defaultEmailRedirectTo = 'kr.ac.daelim.yakri://login-callback/';

  final supabase.SupabaseClient _client;
  final String emailRedirectTo;
  @override
  StaffAccountRepository get staffAccounts => SupabaseStaffAccountRepository(_client);

  @override
  Future<String> fetchDisplayName() async {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AuthRepositoryException('로그인 후 확인해 주세요.');
    final row = await _client.from('profiles').select('display_name').eq('id', id).single();
    return row['display_name'] as String? ?? '';
  }

  @override
  Future<void> updateDisplayName(String name) async {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AuthRepositoryException('로그인 후 확인해 주세요.');
    final trimmed = name.trim();
    if (trimmed.length > 40) throw const AuthRepositoryException('닉네임은 40자 이내로 입력해 주세요.');
    await _client
        .from('profiles')
        .update({'display_name': trimmed.isEmpty ? null : trimmed})
        .eq('id', id);
  }

  @override
  bool get isConfigured => true;

  @override
  AuthUser? get currentUser => _mapUser(_client.auth.currentUser);

  @override
  Stream<AuthUser?> get authStateChanges => _client.auth.onAuthStateChange.map(
    (state) => _mapUser(state.session?.user),
  );

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = _mapUser(response.user);
      if (user == null) {
        throw const AuthRepositoryException('로그인 정보를 확인하지 못했어요.');
      }
      return AuthResult(outcome: AuthOutcome.authenticated, user: user);
    } on supabase.AuthException catch (error) {
      throw AuthRepositoryException(_messageFor(error));
    }
  }

  @override
  Future<AuthResult> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: kIsWeb ? null : emailRedirectTo,
      );
      final user = _mapUser(response.user);
      if (user == null) {
        throw const AuthRepositoryException('회원가입 정보를 확인하지 못했어요.');
      }
      return AuthResult(
        outcome: response.session == null
            ? AuthOutcome.emailVerificationRequired
            : AuthOutcome.authenticated,
        user: user,
      );
    } on supabase.AuthException catch (error) {
      throw AuthRepositoryException(_messageFor(error));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await const PatientInquiryLiveActivity().stop();
      await const StaffLiveActivityService().stop();
      await signOutWithPushCleanup(
        cleanup: () => staffPushManagerFor(_client).disable(),
        signOut: () => _client.auth.signOut(),
      );
    } on supabase.AuthException catch (error) {
      throw AuthRepositoryException(_messageFor(error));
    }
  }

  @override
  Future<void> deleteCurrentAccount({required String password}) async {
    if (_client.auth.currentSession == null) {
      throw const AccountDeletionException('세션이 만료됐어요. 다시 로그인해 주세요.');
    }
    final owner = _client.auth.currentSession!.user.id;
    try {
      await _client.functions.invoke(
        'delete-account',
        body: <String, Object>{'password': password, 'confirmation': 'DELETE'},
      );
      await const PatientInquiryLiveActivity().stop();
      await const StaffLiveActivityService().stop();
      try {
        await staffPushManagerFor(_client)
            .clearAfterAccountDeletion(owner)
            .timeout(const Duration(seconds: 4));
      } catch (_) {}
      try {
        await PendingDemoRequests().clearOwner(owner);
      } on Object {
        try {
          await _client.auth.signOut(scope: supabase.SignOutScope.local);
        } on Object {
          /* Server account already deleted. */
        }
        throw const AccountDeletionException(
          '서버 계정은 삭제됐지만 이 기기의 미완료 요청 정보를 지우지 못했어요. 앱의 기기 저장 정보를 확인해 주세요.',
        );
      }
      await _client.auth.signOut(scope: supabase.SignOutScope.local);
    } on supabase.FunctionException catch (error) {
      final details = error.details;
      final message = details is Map<String, dynamic> ? details['message'] : null;
      throw AccountDeletionException(
        message is String && message.isNotEmpty ? message : '계정 삭제를 완료하지 못했어요. 잠시 후 다시 시도해 주세요.',
      );
    } on supabase.AuthException {
      // 서버 삭제가 성공했다면 로컬 세션은 다음 앱 시작 때도 유효하지 않다.
      return;
    }
  }

  AuthUser? _mapUser(supabase.User? user) {
    if (user == null) return null;
    return AuthUser(
      id: user.id,
      email: user.email ?? '',
      emailConfirmed: user.emailConfirmedAt != null,
    );
  }

  String _messageFor(supabase.AuthException error) {
    return switch (error.code) {
      'invalid_credentials' => '이메일 또는 비밀번호가 일치하지 않습니다.',
      'email_not_confirmed' => '이메일 인증을 완료한 뒤 다시 로그인해 주세요.',
      'user_already_exists' => '이미 가입된 이메일이에요.',
      'weak_password' => '조금 더 안전한 비밀번호를 사용해 주세요.',
      'over_email_send_rate_limit' => '인증 메일 요청이 너무 많아요. 잠시 후 다시 시도해 주세요.',
      _ => '인증 요청을 완료하지 못했어요. 잠시 후 다시 시도해 주세요.',
    };
  }
}
