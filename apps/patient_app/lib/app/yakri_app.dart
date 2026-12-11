import 'package:yakri_patient/data/repositories/consent_evidence_repository.dart';
import 'package:yakri_patient/ui/features/consent/views/consent_evidence_gate.dart';
import 'package:yakri_patient/l10n/app_localizations.dart';
import 'package:yakri_patient/ui/core/localization/app_language_controller.dart';
import 'package:yakri_patient/data/repositories/app_language_repository.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_account_gate.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_content_switcher.dart';

import 'dart:async';

import 'package:yakri_patient/data/repositories/symptom_search_repository.dart';

import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/onboarding_repository.dart';
import 'package:yakri_patient/data/repositories/prescription_ocr_repository.dart';
import 'package:yakri_patient/data/repositories/saved_medicine_repository.dart';
import 'package:yakri_patient/data/repositories/service_scope_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/ui/features/auth/views/auth_screen.dart';
import 'package:yakri_patient/ui/features/home/views/home_screen.dart';
import 'package:yakri_patient/ui/features/onboarding/views/onboarding_screen.dart';
import 'package:yakri_patient/ui/features/splash/views/splash_screen.dart';
import 'package:yakri_patient/data/repositories/preview_repositories.dart';
import 'package:yakri_patient/data/repositories/saved_pharmacy_repository.dart';
import 'package:yakri_patient/ui/core/widgets/saved_pharmacy_scope.dart';
import 'package:yakri_patient/ui/features/shop/shop_controller.dart';
import 'package:yakri_patient/data/repositories/app_preferences_repository.dart';
import 'package:yakri_patient/ui/core/preferences/app_preferences_controller.dart';

class YakriApp extends StatelessWidget {
  const YakriApp({
    required this.authRepository,
    required this.agreementRepository,
    required this.medicineCatalogRepository,
    required this.onboardingRepository,
    super.key,
    this.inquiryRepository,
    this.locationRepository,
    this.prescriptionOcrRepository,
    this.savedMedicineRepository,
    this.serviceScopeRepository,
    this.showSplash = true,
    this.showOnboarding,
    this.symptomSearchRepository,
    this.languageController,
    this.preferencesController,
  });

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final MedicineCatalogRepository medicineCatalogRepository;
  final OnboardingRepository onboardingRepository;
  final InquiryRepository? inquiryRepository;
  final LocationRepository? locationRepository;
  final PrescriptionOcrRepository? prescriptionOcrRepository;
  final SavedMedicineRepository? savedMedicineRepository;
  final ServiceScopeRepository? serviceScopeRepository;
  final bool showSplash;
  final bool? showOnboarding;
  final SymptomSearchRepository? symptomSearchRepository;

  final AppLanguageController? languageController;

  /// 화면·알림 설정. 없으면 메모리에만 두는 기본값을 쓴다(테스트·미리보기).
  final AppPreferencesController? preferencesController;

  @override
  Widget build(BuildContext context) => _PreferencesRoot(
    controller: preferencesController,
    builder: (preferences) => _LanguageRoot(
      controller: languageController,
      builder: (controller) {
        // 상태바 아이콘은 실제로 그려질 배경 밝기를 따라야 읽힌다.
        final isDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
        return AnnotatedRegion(
          value: isDark ? YakriTheme.darkSystemOverlay : YakriTheme.lightSystemOverlay,
          child: ShopRoot(
            builder: (messengerKey) => MaterialApp(
              scaffoldMessengerKey: messengerKey,
              builder: (context, child) => AppPreferencesScope.applyTo(
                context,
                preferences.preferences,
                child ?? const SizedBox.shrink(),
              ),
              debugShowCheckedModeBanner: false,
              onGenerateTitle: (context) => AppLocalizations.of(context)!.appName,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: controller.locale,
              localeResolutionCallback: (device, supported) =>
                  AppLanguageController.resolve(device),
              theme: YakriTheme.light,
              darkTheme: YakriTheme.dark,
              themeMode: preferences.preferences.themeMode,
              home: _LaunchGate(
                authRepository: authRepository,
                agreementRepository: agreementRepository,
                medicineCatalogRepository: medicineCatalogRepository,
                onboardingRepository: onboardingRepository,
                inquiryRepository: inquiryRepository,
                locationRepository: locationRepository,
                prescriptionOcrRepository: prescriptionOcrRepository,
                savedMedicineRepository: savedMedicineRepository,
                serviceScopeRepository: serviceScopeRepository,
                showSplash: showSplash,
                showOnboarding: showOnboarding,
                symptomSearchRepository: symptomSearchRepository,
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _LaunchGate extends StatefulWidget {
  const _LaunchGate({
    required this.authRepository,
    required this.agreementRepository,
    required this.medicineCatalogRepository,
    required this.onboardingRepository,
    required this.showSplash,
    required this.showOnboarding,
    required this.inquiryRepository,
    required this.locationRepository,
    required this.prescriptionOcrRepository,
    required this.savedMedicineRepository,
    required this.serviceScopeRepository,
    required this.symptomSearchRepository,
  });

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final MedicineCatalogRepository medicineCatalogRepository;
  final OnboardingRepository onboardingRepository;
  final bool showSplash;
  final bool? showOnboarding;
  final InquiryRepository? inquiryRepository;
  final LocationRepository? locationRepository;
  final PrescriptionOcrRepository? prescriptionOcrRepository;
  final SavedMedicineRepository? savedMedicineRepository;
  final ServiceScopeRepository? serviceScopeRepository;
  final SymptomSearchRepository? symptomSearchRepository;

  @override
  State<_LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<_LaunchGate> {
  late _LaunchStage _stage = widget.showSplash ? _LaunchStage.splash : _stageAfterSplashOverride();
  bool _enteredFromAuth = false;
  StreamSubscription<AuthUser?>? _authSubscription;

  /// null이면 시작 화면, 아니면 이메일 화면(true = 회원가입으로 시작).
  bool? _authForm;

  /// "건너뛰기"로 들어온 둘러보기 모드. 서버 없이 예시 데이터로 화면을 보여준다.
  PreviewAuthRepository? _preview;
  StreamSubscription<AuthUser?>? _previewSubscription;
  final _previewSavedPharmacy = MemorySavedPharmacyRepository(
    const SavedPharmacy(id: 'shop-1', name: '은행동온누리약국'),
  );

  void _enterPreview() {
    final preview = PreviewAuthRepository();
    _previewSubscription = preview.authStateChanges.listen((user) {
      if (user == null) _exitPreview();
    });
    setState(() {
      _preview = preview;
      _enteredFromAuth = true;
    });
  }

  void _exitPreview() {
    if (!mounted || _preview == null) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _previewSubscription?.cancel();
    _previewSubscription = null;
    final preview = _preview!;
    setState(() {
      _preview = null;
      _enteredFromAuth = false;
    });
    preview.dispose();
  }

  @override
  void initState() {
    super.initState();
    var identity = widget.authRepository.currentUser?.id;
    _authSubscription = widget.authRepository.authStateChanges.listen(
      (user) {
        if (!mounted || user?.id == identity) return;
        final previous = identity;
        identity = user?.id;
        if (previous == null && user != null) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
        setState(() {});
      },
      onError: (Object error, StackTrace stackTrace) {
        // A temporary refresh error must not discard the locally restored session.
      },
    );
    if (!widget.showSplash && widget.showOnboarding == null) {
      _resolveOnboarding();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _previewSubscription?.cancel();
    _preview?.dispose();
    super.dispose();
  }

  _LaunchStage _stageAfterSplashOverride() {
    return switch (widget.showOnboarding) {
      true => _LaunchStage.onboarding,
      false => _LaunchStage.ready,
      null => _LaunchStage.resolving,
    };
  }

  Future<void> _resolveOnboarding() async {
    final shouldShow = widget.showOnboarding ?? !await widget.onboardingRepository.isCompleted();
    if (!mounted) return;
    setState(
      () => _stage = shouldShow ? _LaunchStage.onboarding : _LaunchStage.ready,
    );
  }

  Widget _withStaffAccount(Widget child) {
    final agreements = widget.agreementRepository;
    if (agreements is ConsentEvidenceProvider) {
      child = ConsentEvidenceGate(
        key: ValueKey('consent-${widget.authRepository.currentUser?.id}'),
        repository: (agreements as ConsentEvidenceProvider).consentEvidence,
        child: child,
      );
    }
    final repository = widget.authRepository;
    if (repository is! StaffAccountProvider) return child;
    return StaffAccountGate(
      key: ValueKey(repository.currentUser?.id),
      repository: (repository as StaffAccountProvider).staffAccounts,
      authRepository: repository,
      agreementRepository: widget.agreementRepository,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_stage == _LaunchStage.ready) {
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      final preview = _preview;
      final isAuthenticated = widget.authRepository.currentUser != null || preview != null;
      return AnimatedSwitcher(
        key: const Key('auth-home-transition'),
        duration: reduceMotion || !isAuthenticated ? Duration.zero : YakriMotion.routeTotal,
        reverseDuration: reduceMotion || !isAuthenticated ? Duration.zero : YakriMotion.routeTotal,
        transitionBuilder: (child, animation) => YakriFadeThrough(
          animation: animation,
          webMotion: true,
          spatialMotion: child.key != const ValueKey('launch-home'),
          fadeKey: child.key == const ValueKey('launch-home')
              ? const Key('launch-home-fade')
              : null,
          child: child,
        ),
        child: !isAuthenticated
            ? _authForm == null
                  ? AuthWelcomeScreen(
                      key: const ValueKey('launch-welcome'),
                      onLogin: () => setState(() => _authForm = false),
                      onSignUp: () => setState(() => _authForm = true),
                      onSkip: _enterPreview,
                    )
                  : AuthScreen(
                      key: ValueKey('launch-auth-$_authForm'),
                      startInSignUp: _authForm!,
                      onBack: () => setState(() => _authForm = null),
                      repository: widget.authRepository,
                      agreementRepository: widget.agreementRepository,
                      onAuthenticated: () {
                        if (mounted) {
                          setState(() => _enteredFromAuth = true);
                        }
                      },
                      onSkip: _enterPreview,
                    )
            : preview != null
            ? SavedPharmacyScope(
                key: const ValueKey('launch-preview'),
                repository: _previewSavedPharmacy,
                child: HomeScreen(
                  authRepository: preview,
                  agreementRepository: const PreviewAgreementRepository(),
                  medicineCatalogRepository: const PreviewMedicineCatalogRepository(),
                  locationRepository: widget.locationRepository,
                  prescriptionOcrRepository: widget.prescriptionOcrRepository,
                  savedMedicineRepository: const SharedPreferencesSavedMedicineRepository(),
                  serviceScopeRepository: widget.serviceScopeRepository,
                  previewMode: true,
                  onExitPreview: () => preview.signOut(),
                  pharmacyDirectoryRepository: const PreviewPharmacyDirectoryRepository(),
                  entryTransitionDuration: reduceMotion ? Duration.zero : YakriMotion.routeTotal,
                ),
              )
            : _withStaffAccount(
                HomeScreen(
                  key: const ValueKey('launch-home'),
                  authRepository: widget.authRepository,
                  agreementRepository: widget.agreementRepository,
                  medicineCatalogRepository: widget.medicineCatalogRepository,
                  inquiryRepository: widget.inquiryRepository,
                  locationRepository: widget.locationRepository,
                  prescriptionOcrRepository: widget.prescriptionOcrRepository,
                  savedMedicineRepository: widget.savedMedicineRepository,
                  serviceScopeRepository: widget.serviceScopeRepository,
                  symptomSearchRepository: widget.symptomSearchRepository,
                  entryTransitionDuration: _enteredFromAuth && !reduceMotion
                      ? YakriMotion.routeTotal
                      : Duration.zero,
                ),
              ),
      );
    }
    return switch (_stage) {
      _LaunchStage.splash => SplashScreen(
        onFinished: () {
          if (!mounted) return;
          setState(() => _stage = _stageAfterSplashOverride());
          if (_stage == _LaunchStage.resolving) _resolveOnboarding();
        },
      ),
      _LaunchStage.resolving => const _StartupLoadingScreen(),
      _LaunchStage.onboarding => OnboardingScreen(
        repository: widget.onboardingRepository,
        onCompleted: () => setState(() => _stage = _LaunchStage.ready),
      ),
      _LaunchStage.ready => const _StartupLoadingScreen(),
    };
  }
}

enum _LaunchStage { splash, resolving, onboarding, ready }

class _StartupLoadingScreen extends StatelessWidget {
  const _StartupLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Semantics(
          label: '앱을 준비하고 있어요',
          child: const CircularProgressIndicator(),
        ),
      ),
    );
  }
}

class _LanguageRoot extends StatefulWidget {
  const _LanguageRoot({required this.controller, required this.builder});
  final AppLanguageController? controller;
  final Widget Function(AppLanguageController) builder;
  @override
  State<_LanguageRoot> createState() => _LanguageRootState();
}

class _LanguageRootState extends State<_LanguageRoot> {
  late AppLanguageController _controller =
      widget.controller ?? AppLanguageController(MemoryAppLanguageRepository());
  @override
  void didUpdateWidget(covariant _LanguageRoot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller == null) _controller.dispose();
      _controller = widget.controller ?? AppLanguageController(MemoryAppLanguageRepository());
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppLanguageScope(
    controller: _controller,
    child: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => widget.builder(_controller),
    ),
  );
}

class _PreferencesRoot extends StatefulWidget {
  const _PreferencesRoot({required this.controller, required this.builder});
  final AppPreferencesController? controller;
  final Widget Function(AppPreferencesController) builder;
  @override
  State<_PreferencesRoot> createState() => _PreferencesRootState();
}

class _PreferencesRootState extends State<_PreferencesRoot> {
  late AppPreferencesController _controller =
      widget.controller ?? AppPreferencesController(MemoryAppPreferencesRepository());

  @override
  void didUpdateWidget(covariant _PreferencesRoot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller == null) _controller.dispose();
      _controller = widget.controller ?? AppPreferencesController(MemoryAppPreferencesRepository());
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPreferencesScope(
    controller: _controller,
    child: ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => widget.builder(_controller),
    ),
  );
}
