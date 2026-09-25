import 'dart:async';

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

  @override
  Widget build(BuildContext context) {
    // 상태바 아이콘은 실제로 그려질 배경 밝기를 따라야 읽힌다.
    final isDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    return AnnotatedRegion(
      value: isDark ? YakriTheme.darkSystemOverlay : YakriTheme.lightSystemOverlay,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'YakRi',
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
        ),
      ),
    );
  }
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

  @override
  State<_LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<_LaunchGate> {
  late _LaunchStage _stage = widget.showSplash ? _LaunchStage.splash : _stageAfterSplashOverride();
  StreamSubscription<AuthUser?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = widget.authRepository.authStateChanges.listen(
      (user) {
        if (!mounted || user != null) return;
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

  @override
  Widget build(BuildContext context) {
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
      _LaunchStage.ready when widget.authRepository.currentUser == null => AuthScreen(
        repository: widget.authRepository,
        agreementRepository: widget.agreementRepository,
        onAuthenticated: () {
          if (mounted) setState(() {});
        },
      ),
      _LaunchStage.ready => HomeScreen(
        authRepository: widget.authRepository,
        agreementRepository: widget.agreementRepository,
        medicineCatalogRepository: widget.medicineCatalogRepository,
        inquiryRepository: widget.inquiryRepository,
        locationRepository: widget.locationRepository,
        prescriptionOcrRepository: widget.prescriptionOcrRepository,
        savedMedicineRepository: widget.savedMedicineRepository,
        serviceScopeRepository: widget.serviceScopeRepository,
      ),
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
