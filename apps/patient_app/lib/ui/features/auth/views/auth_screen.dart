import 'dart:async';

import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/features/auth/view_models/auth_view_model.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.repository,
    required this.agreementRepository,
    super.key,
  });

  final AuthRepository repository;
  final AgreementRepository agreementRepository;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late final AuthViewModel _viewModel;
  StreamSubscription<AuthUser?>? _authSubscription;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  var _acceptedServiceTerms = false;
  var _acceptedPrivacyPolicy = false;
  var _obscurePassword = true;
  var _isVerificationDialogOpen = false;
  var _receivedConfirmedSession = false;

  @override
  void initState() {
    super.initState();
    _viewModel = AuthViewModel(widget.repository, widget.agreementRepository)
      ..addListener(_refresh);
    _authSubscription = widget.repository.authStateChanges.listen(
      _handleAuthStateChange,
    );
  }

  void _handleAuthStateChange(AuthUser? user) {
    if (!mounted || user == null || _viewModel.state != AuthSubmissionState.verificationRequired) {
      return;
    }

    _receivedConfirmedSession = true;
    if (_isVerificationDialogOpen) {
      Navigator.of(context, rootNavigator: true).pop();
      return;
    }
    Navigator.of(context).pop(true);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _viewModel.removeListener(_refresh);
    _viewModel.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final result = await _viewModel.submit(
      email: _emailController.text,
      password: _passwordController.text,
      passwordConfirmation: _confirmationController.text,
      acceptedTerms: _acceptedServiceTerms && _acceptedPrivacyPolicy,
    );
    if (!mounted || result == null) return;

    if (result.outcome == AuthOutcome.authenticated) {
      Navigator.of(context).pop(true);
      return;
    }

    _isVerificationDialogOpen = true;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('인증 메일을 확인해 주세요'),
        content: Text(
          '${result.user.email}로 보낸 링크를 누른 뒤 로그인해 주세요.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
    _isVerificationDialogOpen = false;
    if (!mounted) return;
    if (_receivedConfirmedSession) {
      Navigator.of(context).pop(true);
      return;
    }
    _viewModel.changeMode(AuthMode.signIn);
  }

  void _showPolicy(String title, String body) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text(body, style: const TextStyle(height: 1.55)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSignUp = _viewModel.mode == AuthMode.signUp;
    return Scaffold(
      key: const Key('auth-screen'),
      appBar: AppBar(title: const Text('계정')),
      body: SafeArea(
        child: AdaptiveBody(
          maxWidth: 520,
          child: ListView(
            padding: const EdgeInsets.only(top: 16, bottom: 32),
            children: [
              const Text(
                '문의 내용을 안전하게\n이어갈 수 있어요',
                style: TextStyle(
                  color: YakriColors.inkNavy,
                  fontSize: 28,
                  height: 1.25,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '검색은 로그인 없이 가능하며, 약국에 문의를 보낼 때만 계정이 필요해요.',
                style: TextStyle(color: YakriColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 24),
              SegmentedButton<AuthMode>(
                segments: const [
                  ButtonSegment(value: AuthMode.signIn, label: Text('로그인')),
                  ButtonSegment(value: AuthMode.signUp, label: Text('회원가입')),
                ],
                selected: {_viewModel.mode},
                onSelectionChanged: _viewModel.isSubmitting
                    ? null
                    : (selection) => _viewModel.changeMode(selection.first),
              ),
              if (!widget.repository.isConfigured) ...[
                const SizedBox(height: 16),
                const _ConfigurationNotice(),
              ],
              const SizedBox(height: 22),
              TextField(
                key: const Key('auth-email-field'),
                controller: _emailController,
                enabled: !_viewModel.isSubmitting,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                decoration: InputDecoration(
                  labelText: '이메일',
                  hintText: 'name@example.com',
                  errorText: _viewModel.emailError,
                  prefixIcon: const Icon(Icons.mail_outline_rounded),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('auth-password-field'),
                controller: _passwordController,
                enabled: !_viewModel.isSubmitting,
                obscureText: _obscurePassword,
                autofillHints: isSignUp
                    ? const [AutofillHints.newPassword]
                    : const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: '비밀번호',
                  helperText: isSignUp ? '8자 이상 입력해 주세요.' : null,
                  errorText: _viewModel.passwordError,
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword ? '비밀번호 보기' : '비밀번호 숨기기',
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    ),
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
              if (isSignUp) ...[
                const SizedBox(height: 14),
                TextField(
                  key: const Key('auth-password-confirmation-field'),
                  controller: _confirmationController,
                  enabled: !_viewModel.isSubmitting,
                  obscureText: _obscurePassword,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: InputDecoration(
                    labelText: '비밀번호 확인',
                    errorText: _viewModel.passwordConfirmationError,
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                _AgreementTile(
                  key: const Key('service-terms-checkbox'),
                  value: _acceptedServiceTerms,
                  label: '[필수] 서비스 이용약관',
                  onChanged: (value) => setState(() => _acceptedServiceTerms = value),
                  onOpen: () => _showPolicy(
                    '서비스 이용약관 핵심 안내',
                    'Yakri는 약국의 직접 응답을 전달하며 의약품을 추천하거나 조제 가능 여부를 확정하지 않습니다. 현재는 프로토타입용 핵심 안내이며 출시 전 전문 검토를 거친 약관으로 교체합니다.',
                  ),
                ),
                _AgreementTile(
                  key: const Key('privacy-policy-checkbox'),
                  value: _acceptedPrivacyPolicy,
                  label: '[필수] 개인정보 처리방침',
                  onChanged: (value) => setState(() => _acceptedPrivacyPolicy = value),
                  onOpen: () => _showPolicy(
                    '개인정보 처리방침 핵심 안내',
                    '계정에는 이메일만 사용합니다. 처방전 원본과 정확한 위치는 기본적으로 서버에 저장하지 않습니다. 현재는 프로토타입용 핵심 안내이며 출시 전 보관 기간과 삭제 절차를 포함한 전문으로 교체합니다.',
                  ),
                ),
                if (_viewModel.termsError != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, top: 4),
                    child: Text(
                      _viewModel.termsError!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
              ],
              if (_viewModel.errorMessage != null) ...[
                const SizedBox(height: 14),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _viewModel.errorMessage!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              FilledButton(
                key: const Key('auth-submit-button'),
                onPressed: _viewModel.isSubmitting ? null : _submit,
                child: _viewModel.isSubmitting
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Text(
                        _viewModel.hasPendingAgreement
                            ? '약관 동의 저장 다시 시도'
                            : isSignUp
                            ? '계정 만들기'
                            : '로그인',
                      ),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: _viewModel.isSubmitting ? null : () => Navigator.of(context).pop(false),
                child: const Text('지금은 둘러보기'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConfigurationNotice extends StatelessWidget {
  const _ConfigurationNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: YakriColors.roadIvory,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              '현재 빌드는 인증 서버 설정이 없어 화면만 확인할 수 있어요.',
              style: TextStyle(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _AgreementTile extends StatelessWidget {
  const _AgreementTile({
    required this.value,
    required this.label,
    required this.onChanged,
    required this.onOpen,
    super.key,
  });

  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Checkbox(value: value, onChanged: (next) => onChanged(next ?? false)),
        Expanded(child: Text(label)),
        TextButton(onPressed: onOpen, child: const Text('보기')),
      ],
    );
  }
}
