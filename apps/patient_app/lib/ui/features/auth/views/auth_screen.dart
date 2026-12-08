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
      backgroundColor: context.palette.canvas,
      body: SafeArea(
        child: Column(
          children: [
            YakriExpandablePanel(
              expanded: isSignUp || canPop,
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
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: IconButton(
                          tooltip: isSignUp
                              ? '로그인으로 돌아가기'
                              : MaterialLocalizations.of(context).backButtonTooltip,
                          onPressed: YakriButtonHaptics.tap(
                            isSignUp
                                ? () => _changeMode(AuthMode.signIn)
                                : () => Navigator.of(context).maybePop(),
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
                          _AuthHeading(isSignUp: isSignUp, brandAnchor: _brandAnchor),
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
                            const _ConfigurationNotice(),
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
