import 'dart:async';

import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/features/auth/view_models/auth_view_model.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.repository,
    required this.agreementRepository,
    this.onAuthenticated,
    super.key,
  });

  final AuthRepository repository;
  final AgreementRepository agreementRepository;
  final VoidCallback? onAuthenticated;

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
      onError: (Object error, StackTrace stackTrace) {
        // Submission errors are shown by the ViewModel; refresh failures retain this screen.
      },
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
    _finishAuthenticated();
  }

  void _finishAuthenticated() {
    if (widget.onAuthenticated case final callback?) {
      callback();
    } else {
      Navigator.of(context).pop(true);
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _changeMode(AuthMode mode) {
    if (_viewModel.mode == mode || _viewModel.isSubmitting) return;
    _viewModel.changeMode(mode);
    _confirmationController.clear();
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
      _finishAuthenticated();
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
      _finishAuthenticated();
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
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return Scaffold(
      key: const Key('auth-screen'),
      backgroundColor: context.palette.canvas,
      appBar: isSignUp || canPop
          ? YakriAppBar(
              context: context,
              title: const SizedBox.shrink(),
              automaticallyImplyLeading: !isSignUp,
              leading: isSignUp
                  ? IconButton(
                      tooltip: '로그인으로 돌아가기',
                      onPressed: () => _changeMode(AuthMode.signIn),
                      icon: const Icon(LucideIcons.arrowLeft),
                    )
                  : null,
            )
          : null,
      body: SafeArea(
        child: AdaptiveBody(
          maxWidth: 480,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(4, isSignUp || canPop ? 28 : 56, 4, 36),
            children: [
              _AuthHeading(isSignUp: isSignUp),
              const SizedBox(height: 40),
              if (!widget.repository.isConfigured) ...[
                const _ConfigurationNotice(),
                const SizedBox(height: 22),
              ],
              AutofillGroup(
                child: Column(
                  key: Key(isSignUp ? 'sign-up-form' : 'sign-in-form'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _FieldLabel('이메일'),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('auth-email-field'),
                      controller: _emailController,
                      enabled: !_viewModel.isSubmitting,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(
                        hintText: '이메일 주소',
                        errorText: _viewModel.emailError,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const _FieldLabel('비밀번호'),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('auth-password-field'),
                      controller: _passwordController,
                      enabled: !_viewModel.isSubmitting,
                      obscureText: _obscurePassword,
                      textInputAction: isSignUp ? TextInputAction.next : TextInputAction.done,
                      autofillHints: isSignUp
                          ? const [AutofillHints.newPassword]
                          : const [AutofillHints.password],
                      decoration: InputDecoration(
                        hintText: isSignUp ? '8자 이상 입력' : '비밀번호',
                        errorText: _viewModel.passwordError,
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword ? '비밀번호 보기' : '비밀번호 숨기기',
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          icon: Icon(
                            _obscurePassword ? LucideIcons.eye : LucideIcons.eyeOff,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                    if (isSignUp) ...[
                      const SizedBox(height: 24),
                      const _FieldLabel('비밀번호 확인'),
                      const SizedBox(height: 8),
                      TextField(
                        key: const Key('auth-password-confirmation-field'),
                        controller: _confirmationController,
                        enabled: !_viewModel.isSubmitting,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: InputDecoration(
                          hintText: '비밀번호 다시 입력',
                          errorText: _viewModel.passwordConfirmationError,
                        ),
                      ),
                      const SizedBox(height: 26),
                      Container(
                        key: const Key('sign-up-extra-fields'),
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: context.palette.border),
                            bottom: BorderSide(color: context.palette.border),
                          ),
                        ),
                        child: Column(
                          children: [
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
                          ],
                        ),
                      ),
                      if (_viewModel.termsError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _viewModel.termsError!,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ],
                    ],
                    if (_viewModel.errorMessage != null) ...[
                      const SizedBox(height: 18),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _viewModel.errorMessage!,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),
                    FilledButton(
                      key: const Key('auth-submit-button'),
                      onPressed: _viewModel.isSubmitting ? null : _submit,
                      child: _viewModel.isSubmitting
                          ? SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: context.palette.onFillStrong,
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
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                children: [
                  Text(
                    isSignUp ? '이미 계정이 있나요?' : 'YakRi가 처음이신가요?',
                    style: TextStyle(color: context.palette.textSecondary),
                  ),
                  TextButton(
                    key: const Key('auth-mode-link'),
                    onPressed: _viewModel.isSubmitting
                        ? null
                        : () => _changeMode(isSignUp ? AuthMode.signIn : AuthMode.signUp),
                    child: Text(isSignUp ? '로그인' : '회원가입'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthHeading extends StatelessWidget {
  const _AuthHeading({required this.isSignUp});

  final bool isSignUp;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(YakriRadius.md),
              child: Image.asset(
                'assets/images/yakri-brandmark.png',
                width: 36,
                height: 36,
                filterQuality: FilterQuality.high,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'YakRi',
              style: TextStyle(
                color: context.palette.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 40),
        Text(
          isSignUp ? '계정 만들기' : '로그인',
          style: TextStyle(
            color: context.palette.textPrimary,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isSignUp ? '이메일로 YakRi를 시작하세요.' : '약품 검색과 약국 문의를 이어가세요.',
          style: TextStyle(
            color: context.palette.textSecondary,
            fontSize: 15,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        color: context.palette.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w700,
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
        color: context.palette.roadIvory,
        borderRadius: BorderRadius.circular(YakriRadius.md),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.info, size: 20),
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
