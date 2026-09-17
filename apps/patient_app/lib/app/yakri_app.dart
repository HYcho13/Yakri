import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/onboarding_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/home/views/home_screen.dart';
import 'package:yakri_patient/ui/features/onboarding/views/onboarding_screen.dart';
import 'package:yakri_patient/ui/features/splash/views/splash_screen.dart';

class YakriApp extends StatelessWidget {
  const YakriApp({
    required this.authRepository,
    required this.agreementRepository,
    required this.onboardingRepository,
    super.key,
    this.showSplash = true,
    this.showOnboarding,
  });

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final OnboardingRepository onboardingRepository;
  final bool showSplash;
  final bool? showOnboarding;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Yakri',
      theme: YakriTheme.light,
      home: _LaunchGate(
        authRepository: authRepository,
        agreementRepository: agreementRepository,
        onboardingRepository: onboardingRepository,
        showSplash: showSplash,
        showOnboarding: showOnboarding,
      ),
    );
  }
}

class _LaunchGate extends StatefulWidget {
  const _LaunchGate({
    required this.authRepository,
    required this.agreementRepository,
    required this.onboardingRepository,
    required this.showSplash,
    required this.showOnboarding,
  });

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final OnboardingRepository onboardingRepository;
  final bool showSplash;
  final bool? showOnboarding;

  @override
  State<_LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<_LaunchGate> {
  late _LaunchStage _stage = widget.showSplash ? _LaunchStage.splash : _stageAfterSplashOverride();

  @override
  void initState() {
    super.initState();
    if (!widget.showSplash && widget.showOnboarding == null) {
      _resolveOnboarding();
    }
  }

  _LaunchStage _stageAfterSplashOverride() {
    return switch (widget.showOnboarding) {
      true => _LaunchStage.onboarding,
      false => _LaunchStage.home,
      null => _LaunchStage.resolving,
    };
  }

  Future<void> _resolveOnboarding() async {
    final shouldShow = widget.showOnboarding ?? !await widget.onboardingRepository.isCompleted();
    if (!mounted) return;
    setState(
      () => _stage = shouldShow ? _LaunchStage.onboarding : _LaunchStage.home,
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
        onCompleted: () => setState(() => _stage = _LaunchStage.home),
      ),
      _LaunchStage.home => HomeScreen(
        authRepository: widget.authRepository,
        agreementRepository: widget.agreementRepository,
      ),
    };
  }
}

enum _LaunchStage { splash, resolving, onboarding, home }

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
