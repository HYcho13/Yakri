import 'package:yakri_patient/ui/features/pharmacy/widgets/staff_business_verification.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/theme/yakri_auth_style.dart';
import 'package:flutter/rendering.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_brand_lockup.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_expandable_panel.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_content_switcher.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/features/auth/view_models/auth_view_model.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/views/legal_document_screen.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_mark.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.repository,
    required this.agreementRepository,
    this.onAuthenticated,
    this.onSkip,
    this.onBack,
    this.startInSignUp = false,
    super.key,
  });

  final AuthRepository repository;
  final AgreementRepository agreementRepository;
  final VoidCallback? onAuthenticated;

  /// 있으면 오른쪽 위에 "건너뛰기"를 보여주고, 누르면 서버 없이 둘러보기로 들어간다.
  final VoidCallback? onSkip;

  /// 시작 화면에서 들어왔을 때 뒤로가기로 시작 화면에 돌아간다. 이때 큰 로고 대신
  /// "이메일로 로그인할게요" 머리말을 쓴다(목업 흐름과 같음).
  final VoidCallback? onBack;
  final bool startInSignUp;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  late final AuthViewModel _viewModel;
  StreamSubscription<AuthUser?>? _authSubscription;
  final _scrollController = ScrollController();
  final _brandAnchor = GlobalKey();
  double? _brandEndOffset;
  bool _compactBrandVisible = false;
  bool _brandMeasurementScheduled = false;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  var _staffMode = false;
  DateTime? _businessVerifiedUntil;
  bool _preparingStaffSignup = false;
  var _acceptedServiceTerms = false;
  var _acceptedPrivacyPolicy = false;
  var _obscurePassword = true;
  var _isVerificationDialogOpen = false;
  var _receivedConfirmedSession = false;
  var _authenticationFinished = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateCompactBrand);
    _viewModel = AuthViewModel(widget.repository, widget.agreementRepository)
      ..addListener(_refresh);
    if (widget.startInSignUp) _viewModel.changeMode(AuthMode.signUp);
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
    if (_authenticationFinished) return;
    _authenticationFinished = true;
    if (widget.onAuthenticated case final callback?) {
      callback();
    } else {
      Navigator.of(context).pop(true);
    }
  }

  // Follow actual brand geometry instead of a fixed scroll distance.
  void _scheduleBrandMeasurement() {
    if (_brandMeasurementScheduled) return;
    _brandMeasurementScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _brandMeasurementScheduled = false;
      if (!mounted) return;
      final box = _brandAnchor.currentContext?.findRenderObject();
      if (box is RenderBox && box.hasSize) {
        final viewport = RenderAbstractViewport.maybeOf(box);
        if (viewport != null) {
          _brandEndOffset = viewport.getOffsetToReveal(box, 0).offset + box.size.height;
        }
      }
      _updateCompactBrand();
    });
  }

  void _updateCompactBrand() {
    if (!mounted || !_scrollController.hasClients || _brandEndOffset == null) return;
    final remaining = _brandEndOffset! - _scrollController.offset;
    // Hysteresis avoids flicker near the viewport edge.
    final visible =
        _viewModel.mode == AuthMode.signUp && remaining <= (_compactBrandVisible ? 24 : 10);
    if (visible != _compactBrandVisible) setState(() => _compactBrandVisible = visible);
  }

  /// 시작 화면의 "회원가입"으로 바로 들어온 경우. 뒤로가기는 시작 화면으로 간다.
  bool get _signUpFromWelcome => widget.onBack != null && widget.startInSignUp;

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _changeMode(AuthMode mode) {
    if (_viewModel.mode == mode || _viewModel.isSubmitting || _preparingStaffSignup) return;
    FocusScope.of(context).unfocus();
    _viewModel.changeMode(mode);
    _confirmationController.clear();
    if (mode == AuthMode.signIn) _compactBrandVisible = false;
    _businessVerifiedUntil = null;
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateCompactBrand);
    _scrollController.dispose();
    _authSubscription?.cancel();
    _viewModel.removeListener(_refresh);
    _viewModel.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_staffMode &&
        _viewModel.mode == AuthMode.signUp &&
        !(_businessVerifiedUntil?.isAfter(DateTime.now()) ?? false)) {
      return;
    }
    if (_viewModel.isSubmitting || _preparingStaffSignup) return;
    if (_staffMode &&
        _viewModel.mode == AuthMode.signUp &&
        widget.repository is StaffAccountProvider) {
      setState(() => _preparingStaffSignup = true);
      try {
        await (widget.repository as StaffAccountProvider).staffAccounts.saveStaffIntent(
          _emailController.text.trim(),
          true,
        );
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('가입 유형을 저장하지 못했어요. 다시 시도해 주세요.')));
        }
        return;
      } finally {
        if (mounted) setState(() => _preparingStaffSignup = false);
      }
      if (!mounted || !(_businessVerifiedUntil?.isAfter(DateTime.now()) ?? false)) return;
    }
    final result = await _viewModel.submit(
      email: _emailController.text,
      password: _passwordController.text,
      passwordConfirmation: _confirmationController.text,
      acceptedTerms: _acceptedServiceTerms && _acceptedPrivacyPolicy,
    );
    if (!mounted || result == null) return;
    if (widget.repository is StaffAccountProvider) {
      await (widget.repository as StaffAccountProvider).staffAccounts.saveStaffIntent(
        result.user.email,
        _staffMode,
      );
      if (!mounted) return;
    }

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
            onPressed: YakriButtonHaptics.tap(() => Navigator.of(context).pop()),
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
    _changeMode(AuthMode.signIn);
  }

  void _showPolicy(LegalDocument document) => Navigator.of(context).push(
    YakriRoute<void>(builder: (_) => LegalDocumentScreen(document: document)),
  );

  @override
  Widget build(BuildContext context) {
    _scheduleBrandMeasurement();
    final isSignUp = _viewModel.mode == AuthMode.signUp;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final staffRepository = widget.repository is StaffAccountProvider
        ? (widget.repository as StaffAccountProvider).staffAccounts
        : null;
    final businessReady =
        !_staffMode || !isSignUp || (_businessVerifiedUntil?.isAfter(DateTime.now()) ?? false);
    return Scaffold(
      key: const Key('auth-screen'),
      backgroundColor: widget.onBack != null ? context.palette.surface : context.palette.canvas,
      body: SafeArea(
        child: Column(
          children: [
            YakriExpandablePanel(
              expanded: isSignUp || canPop || widget.onSkip != null || widget.onBack != null,
              child: SizedBox(
                height: kToolbarHeight,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 64),
                      child: IgnorePointer(
                        child: ExcludeSemantics(
                          excluding: !_compactBrandVisible,
                          child: AnimatedSlide(
                            key: const Key('auth-compact-brand-slide'),
                            offset: _compactBrandVisible ? Offset.zero : const Offset(0, .25),
                            duration: MediaQuery.disableAnimationsOf(context)
                                ? Duration.zero
                                : YakriMotion.normal,
                            curve: Curves.easeOutCubic,
                            child: AnimatedOpacity(
                              key: const Key('auth-compact-brand-opacity'),
                              opacity: _compactBrandVisible ? 1 : 0,
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : YakriMotion.normal,
                              child: isSignUp
                                  ? const YakriBrandLockup(
                                      key: Key('auth-compact-brand'),
                                      iconKey: Key('auth-compact-brand-icon'),
                                      compact: true,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (widget.onSkip != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: TextButton(
                            key: const Key('auth-skip-button'),
                            style: TextButton.styleFrom(
                              // 바탕과 다른 색을 써야 버튼으로 보인다(QA: 회색 바탕 위 회색 버튼이 안 보임).
                              backgroundColor: widget.onBack != null
                                  ? context.palette.surfaceMuted
                                  : context.palette.surface,
                              foregroundColor: context.palette.textPrimary,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                            ),
                            onPressed: YakriButtonHaptics.tap(
                              _viewModel.isSubmitting ? null : widget.onSkip,
                            ),
                            child: const Text('건너뛰기'),
                          ),
                        ),
                      ),
                    if (isSignUp || canPop || widget.onBack != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: IconButton(
                            tooltip: isSignUp && !_signUpFromWelcome
                                ? '로그인으로 돌아가기'
                                : MaterialLocalizations.of(context).backButtonTooltip,
                            onPressed: YakriButtonHaptics.tap(
                              isSignUp && !_signUpFromWelcome
                                  ? () => _changeMode(AuthMode.signIn)
                                  : widget.onBack ?? () => Navigator.of(context).maybePop(),
                            ),
                            icon: const Icon(LucideIcons.arrowLeft),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: AdaptiveBody(
                maxWidth: YakriAuthStyle.maxFormWidth,
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    key: const Key('auth-scroll'),
                    controller: _scrollController,
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.symmetric(
                      horizontal: YakriAuthStyle.horizontalInset,
                      vertical: YakriAuthStyle.verticalInset,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (constraints.maxHeight - YakriAuthStyle.verticalInset * 2).clamp(
                          0,
                          double.infinity,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: isSignUp
                            ? MainAxisAlignment.start
                            : MainAxisAlignment.center,
                        children: [
                          if (widget.onBack != null)
                            _WelcomeFormHeading(isSignUp: isSignUp, brandAnchor: _brandAnchor)
                          else
                            _AuthHeading(isSignUp: isSignUp, brandAnchor: _brandAnchor),
                          // 키가 작은 화면에서는 로그인 버튼이 먼저 보이도록 소개를 뺀다.
                          if (!isSignUp &&
                              widget.onBack == null &&
                              constraints.maxHeight >= 640) ...[
                            const SizedBox(height: 22),
                            const _AuthValues(),
                          ],
                          const SizedBox(height: 20),
                          if (widget.repository is StaffAccountProvider) ...[
                            _AuthRoleSegmentBar(
                              key: const Key('auth-role-segment'),
                              staffMode: _staffMode,
                              enabled: !_viewModel.isSubmitting && !_preparingStaffSignup,
                              onChanged: (next) => setState(() {
                                _staffMode = next;
                                _businessVerifiedUntil = null;
                              }),
                            ),
                            YakriExpandablePanel(
                              key: const Key('auth-role-notice'),
                              expanded: _staffMode,
                              child: const Padding(
                                padding: EdgeInsets.only(top: 12),
                                child: Text('로그인 후 약국 정보와 면허·등록 증빙을 제출해 주세요. 승인 상태는 서버에서 확인합니다.'),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          if (!widget.repository.isConfigured) ...[
                            _ConfigurationNotice(canSkip: widget.onSkip != null),
                            const SizedBox(height: 22),
                          ],
                          AutofillGroup(
                            child: Column(
                              key: const Key('auth-form'),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const _FieldLabel('이메일'),
                                const SizedBox(height: 8),
                                TextField(
                                  key: const Key('auth-email-field'),
                                  controller: _emailController,
                                  onChanged: (_) => setState(() => _businessVerifiedUntil = null),
                                  enabled: !_viewModel.isSubmitting && !_preparingStaffSignup,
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
                                  enabled: !_viewModel.isSubmitting && !_preparingStaffSignup,
                                  obscureText: _obscurePassword,
                                  textInputAction: isSignUp
                                      ? TextInputAction.next
                                      : TextInputAction.done,
                                  autofillHints: isSignUp
                                      ? const [AutofillHints.newPassword]
                                      : const [AutofillHints.password],
                                  decoration: InputDecoration(
                                    hintText: isSignUp ? '8자 이상 입력' : '비밀번호',
                                    errorText: _viewModel.passwordError,
                                    suffixIcon: IconButton(
                                      style: IconButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                      ),
                                      tooltip: _obscurePassword ? '비밀번호 보기' : '비밀번호 숨기기',
                                      onPressed: YakriButtonHaptics.tap(
                                        () => setState(() => _obscurePassword = !_obscurePassword),
                                      ),
                                      icon: Icon(
                                        _obscurePassword ? LucideIcons.eye : LucideIcons.eyeOff,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                                YakriExpandablePanel(
                                  key: const Key('auth-sign-up-panel'),
                                  expanded: isSignUp,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      if (_staffMode) ...[
                                        const SizedBox(height: 24),
                                        StaffBusinessVerification(
                                          key: ValueKey('signup-business-$isSignUp'),
                                          repository: staffRepository is StaffBusinessVerifier
                                              ? staffRepository as StaffBusinessVerifier
                                              : null,
                                          email: _emailController.text,
                                          onChanged: (expires, name, address, number) {
                                            if (mounted) {
                                              setState(() => _businessVerifiedUntil = expires);
                                            }
                                          },
                                        ),
                                      ],
                                      const SizedBox(height: 24),
                                      const _FieldLabel('비밀번호 확인'),
                                      const SizedBox(height: 8),
                                      TextField(
                                        key: const Key('auth-password-confirmation-field'),
                                        controller: _confirmationController,
                                        enabled: !_viewModel.isSubmitting && !_preparingStaffSignup,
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
                                              onChanged: (value) =>
                                                  setState(() => _acceptedServiceTerms = value),
                                              onOpen: () => _showPolicy(LegalDocument.terms),
                                            ),
                                            _AgreementTile(
                                              key: const Key('privacy-policy-checkbox'),
                                              value: _acceptedPrivacyPolicy,
                                              label: '[필수] 개인정보 처리방침',
                                              onChanged: (value) =>
                                                  setState(() => _acceptedPrivacyPolicy = value),
                                              onOpen: () => _showPolicy(LegalDocument.privacy),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (_viewModel.termsError != null) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          _viewModel.termsError!,
                                          style: TextStyle(
                                            color: Theme.of(context).colorScheme.error,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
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
                                  onPressed: YakriButtonHaptics.tap(
                                    _viewModel.isSubmitting ||
                                            _preparingStaffSignup ||
                                            !businessReady
                                        ? null
                                        : _submit,
                                  ),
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
                                              ? (_staffMode ? '약국 담당자 가입 신청' : '계정 만들기')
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
                                isSignUp
                                    ? '이미 계정이 있나요?'
                                    : '${YakriBrandLockup.appNameOf(context)}가 처음이신가요?',
                                style: TextStyle(color: context.palette.textSecondary),
                              ),
                              TextButton(
                                key: const Key('auth-mode-link'),
                                onPressed: YakriButtonHaptics.tap(
                                  _viewModel.isSubmitting
                                      ? null
                                      : () => _changeMode(
                                          isSignUp ? AuthMode.signIn : AuthMode.signUp,
                                        ),
                                ),
                                child: Text(isSignUp ? '로그인' : '회원가입'),
                              ),
                            ],
                          ),
                          if (widget.onSkip != null && !isSignUp)
                            Text(
                              '건너뛰면 로그인과 서버 연결 없이 예시 데이터로 둘러볼 수 있어요.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthHeading extends StatelessWidget {
  const _AuthHeading({required this.isSignUp, required this.brandAnchor});

  final bool isSignUp;
  final GlobalKey brandAnchor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: isSignUp ? Alignment.centerLeft : Alignment.center,
          child: YakriBrandLockup(
            key: brandAnchor,
            iconKey: const Key('auth-brand-icon'),
            hero: !isSignUp,
          ),
        ),
        SizedBox(height: isSignUp ? 40 : YakriAuthStyle.heroHeadingGap),
        if (MediaQuery.disableAnimationsOf(context))
          _AuthModeCopy(isSignUp: isSignUp)
        else
          AnimatedSize(
            duration: YakriMotion.contentSwap,
            alignment: Alignment.topLeft,
            curve: const Cubic(.16, 1, .3, 1),
            child: _AuthModeCopy(isSignUp: isSignUp),
          ),
      ],
    );
  }
}

class _AuthModeCopy extends StatelessWidget {
  const _AuthModeCopy({required this.isSignUp});
  final bool isSignUp;
  @override
  Widget build(BuildContext context) => YakriContentSwitcher(
    key: const Key('auth-heading-transition'),
    child: Column(
      key: ValueKey(isSignUp),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isSignUp ? '계정 만들기' : '로그인',
          style: TextStyle(
            color: context.palette.textPrimary,
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isSignUp ? '이메일로 ${YakriBrandLockup.appNameOf(context)}를 시작하세요.' : '약품 검색과 약국 문의를 이어가세요.',
          style: TextStyle(color: context.palette.textSecondary, fontSize: 15, height: 1.45),
        ),
      ],
    ),
  );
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
  const _ConfigurationNotice({this.canSkip = false});
  final bool canSkip;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.palette.roadIvory,
        borderRadius: BorderRadius.circular(YakriRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.info, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              canSkip
                  ? '현재 빌드는 인증 서버 설정이 없어요. 오른쪽 위 건너뛰기로 예시 화면을 볼 수 있어요.'
                  : '현재 빌드는 인증 서버 설정이 없어 화면만 확인할 수 있어요.',
              style: const TextStyle(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthRoleSegmentBar extends StatefulWidget {
  const _AuthRoleSegmentBar({
    required this.staffMode,
    required this.enabled,
    required this.onChanged,
    super.key,
  });

  final bool staffMode;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  State<_AuthRoleSegmentBar> createState() => _AuthRoleSegmentBarState();
}

class _AuthRoleSegmentBarState extends State<_AuthRoleSegmentBar> {
  double? _dragFraction;

  double get _fraction => _dragFraction ?? (widget.staffMode ? 1.0 : 0.0);

  void _select(bool next) {
    if (!widget.enabled) return;
    YakriButtonHaptics.tap(() => widget.onChanged(next))?.call();
  }

  void _handleDragStart(DragStartDetails _) {
    if (!widget.enabled) return;
    setState(() => _dragFraction = widget.staffMode ? 1.0 : 0.0);
  }

  void _handleDragUpdate(DragUpdateDetails details, double trackWidth) {
    if (!widget.enabled || trackWidth <= 0) return;
    final halfWidth = trackWidth / 2;
    if (halfWidth <= 0) return;
    setState(() {
      _dragFraction = (_fraction + details.delta.dx / halfWidth).clamp(0.0, 1.0);
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!widget.enabled) return;
    final velocity = details.primaryVelocity ?? 0;
    final next = velocity > 150
        ? true
        : velocity < -150
        ? false
        : _fraction >= 0.5;
    setState(() => _dragFraction = null);
    if (next != widget.staffMode) {
      _select(next);
    }
  }

  void _handleDragCancel() {
    if (_dragFraction != null) {
      setState(() => _dragFraction = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = (_dragFraction != null || reduceMotion) ? Duration.zero : YakriMotion.normal;
    final alignmentX = (_fraction * 2 - 1).clamp(-1.0, 1.0);
    final outerRadius = BorderRadius.circular(YakriRadius.md);
    final innerRadius = BorderRadius.circular(YakriRadius.md - 4);

    return AnimatedOpacity(
      opacity: widget.enabled ? 1 : 0.6,
      duration: reduceMotion ? Duration.zero : YakriMotion.fast,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final innerWidth = (constraints.maxWidth - 8).clamp(0.0, double.infinity);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: widget.enabled ? _handleDragStart : null,
            onHorizontalDragUpdate: widget.enabled
                ? (details) => _handleDragUpdate(details, innerWidth)
                : null,
            onHorizontalDragEnd: widget.enabled ? _handleDragEnd : null,
            onHorizontalDragCancel: widget.enabled ? _handleDragCancel : null,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: outerRadius,
                border: Border.all(color: palette.border),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedAlign(
                      key: const Key('auth-role-thumb'),
                      alignment: Alignment(alignmentX, 0),
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      child: FractionallySizedBox(
                        widthFactor: 0.5,
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: innerRadius,
                            border: Border.all(
                              color: isDark
                                  ? palette.border
                                  : palette.border.withValues(alpha: 0.7),
                            ),
                            boxShadow: isDark
                                ? null
                                : [
                                    BoxShadow(
                                      color: palette.textPrimary.withValues(alpha: 0.08),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _RoleSegmentOption(
                          label: '일반 사용자',
                          selected: _fraction < 0.5,
                          enabled: widget.enabled,
                          radius: innerRadius,
                          onTap: () => _select(false),
                        ),
                      ),
                      Expanded(
                        child: _RoleSegmentOption(
                          label: '약국 담당자',
                          selected: _fraction >= 0.5,
                          enabled: widget.enabled,
                          radius: innerRadius,
                          onTap: () => _select(true),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RoleSegmentOption extends StatelessWidget {
  const _RoleSegmentOption({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.radius,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final BorderRadius radius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Center(
                child: AnimatedDefaultTextStyle(
                  duration: reduceMotion ? Duration.zero : YakriMotion.fast,
                  style: (Theme.of(context).textTheme.labelLarge ?? const TextStyle(fontSize: 14))
                      .copyWith(
                        color: selected ? palette.textPrimary : palette.textSecondary,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        ),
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
        TextButton(onPressed: YakriButtonHaptics.tap(onOpen), child: const Text('보기')),
      ],
    );
  }
}

/// 로그인 화면에서 약리로 할 수 있는 일을 세 줄로 보여준다.
class _AuthValues extends StatelessWidget {
  const _AuthValues();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      key: const Key('auth-values'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (icon, color, title, body) in const [
          (LucideIcons.store, YakriColors.blue, '가까운 약국에 한 번에 문의', '약국이 직접 재고를 알려줘요'),
          (LucideIcons.star, YakriColors.yellow, '단골 약국 소식', '휴무·입고 소식을 먼저 받아요'),
          (LucideIcons.package, YakriColors.orange, '건강식품·더마 픽업·배달', '미리 결제하고 바로 받아요'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                YakriIconBadge(icon: icon, color: color, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(body, style: TextStyle(color: palette.textSecondary, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 시작 화면 → 이메일 화면의 머리말. 목업의 "이메일로 로그인할게요"와 같다.
class _WelcomeFormHeading extends StatelessWidget {
  const _WelcomeFormHeading({required this.isSignUp, required this.brandAnchor});
  final bool isSignUp;
  final GlobalKey brandAnchor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      key: brandAnchor,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isSignUp ? '회원가입 1 / 2' : '다시 만나서 반가워요',
          style: TextStyle(color: palette.accent, fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          isSignUp ? '이메일로\n가입할게요' : '이메일로\n로그인할게요',
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            height: 1.3,
            letterSpacing: -.8,
          ),
        ),
      ],
    );
  }
}

/// 앱을 처음 열었을 때 보이는 시작 화면. 목업 첫 화면과 같은 구성이다.
class AuthWelcomeScreen extends StatelessWidget {
  const AuthWelcomeScreen({
    required this.onLogin,
    required this.onSignUp,
    this.onSkip,
    super.key,
  });

  final VoidCallback onLogin, onSignUp;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      key: const Key('auth-welcome'),
      backgroundColor: palette.surface,
      body: SafeArea(
        child: AdaptiveBody(
          maxWidth: YakriAuthStyle.maxFormWidth,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: kToolbarHeight,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: onSkip == null
                              ? null
                              : TextButton(
                                  key: const Key('auth-skip-button'),
                                  style: TextButton.styleFrom(
                                    backgroundColor: palette.surfaceMuted,
                                    foregroundColor: palette.textPrimary,
                                    shape: const StadiumBorder(),
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                    textStyle: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  onPressed: YakriButtonHaptics.tap(onSkip),
                                  child: const Text('건너뛰기'),
                                ),
                        ),
                      ),
                      const Spacer(),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: palette.accent.withValues(alpha: .35),
                                blurRadius: 30,
                                offset: const Offset(0, 14),
                                spreadRadius: -14,
                              ),
                            ],
                          ),
                          child: const YakriAppIcon(key: Key('auth-welcome-icon'), size: 68),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Semantics(
                        header: true,
                        child: Text(
                          '약 재고,\n돌아다니며 묻지 말고\n${YakriBrandLockup.appNameOf(context)}로 물어보세요',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            height: 1.3,
                            letterSpacing: -.9,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const _AuthValues(),
                      const Spacer(),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const Key('welcome-login-button'),
                        onPressed: YakriButtonHaptics.tap(onLogin),
                        child: const Text('이메일로 로그인'),
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        key: const Key('welcome-signup-button'),
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.accent.withValues(alpha: .1),
                          foregroundColor: palette.accent,
                        ),
                        onPressed: YakriButtonHaptics.tap(onSignUp),
                        child: const Text('회원가입'),
                      ),
                      if (onSkip != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          '건너뛰면 로그인과 서버 연결 없이 예시 데이터로 모든 화면을 볼 수 있어요.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: palette.textSecondary, fontSize: 12, height: 1.5),
                        ),
                      ],
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
