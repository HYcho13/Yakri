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

  @override
  Widget build(BuildContext context) => _LanguageRoot(
    controller: languageController,
    builder: (controller) {
      // 상태바 아이콘은 실제로 그려질 배경 밝기를 따라야 읽힌다.
      final isDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
      return AnnotatedRegion(
        value: isDark ? YakriTheme.darkSystemOverlay : YakriTheme.lightSystemOverlay,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (context) => AppLocalizations.of(context)!.appName,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: controller.locale,
          localeResolutionCallback: (device, supported) => AppLanguageController.resolve(device),
          theme: YakriTheme.light,
          darkTheme: YakriTheme.dark,
          themeMode: ThemeMode.system,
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
      );
    },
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
      final isAuthenticated = widget.authRepository.currentUser != null;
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
            ? AuthScreen(
                key: const ValueKey('launch-auth'),
                repository: widget.authRepository,
                agreementRepository: widget.agreementRepository,
                onAuthenticated: () {
                  if (mounted) {
                    setState(() => _enteredFromAuth = true);
                  }
                },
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
