import 'package:yakri_patient/data/repositories/pharmacy_guide_repository.dart';
import 'package:yakri_patient/ui/features/help/views/pharmacy_guide_lookup_screen.dart';
import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';

import 'dart:async';

import 'package:yakri_patient/data/repositories/symptom_search_repository.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_setup_screen.dart';

import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/data/repositories/prescription_ocr_repository.dart';
import 'package:yakri_patient/data/repositories/profile_repository.dart';
import 'package:yakri_patient/data/repositories/saved_medicine_repository.dart';
import 'package:yakri_patient/data/repositories/service_scope_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/history/views/inquiry_history_screen.dart';
import 'package:yakri_patient/ui/features/home/widgets/service_scope_dialog.dart';
import 'package:yakri_patient/ui/features/help/views/service_help_screen.dart';
import 'package:yakri_patient/ui/features/wellness/views/wellness_screen.dart';
import 'package:yakri_patient/ui/features/medications/views/saved_medicines_screen.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';
import 'package:yakri_patient/ui/features/search/views/prescription_flow_screen.dart';
import 'package:yakri_patient/ui/features/search/views/prescription_review_screen.dart';
import 'package:yakri_patient/ui/features/settings/views/settings_screen.dart';
import 'package:yakri_patient/ui/features/settings/views/account_screen.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_home_reveal.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_glass_surface.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.authRepository,
    required this.agreementRepository,
    required this.medicineCatalogRepository,
    super.key,
    this.inquiryRepository,
    this.locationRepository,
    this.prescriptionOcrRepository,
    this.savedMedicineRepository,
    this.serviceScopeRepository,
    this.entryTransitionDuration = Duration.zero,
    this.symptomSearchRepository,
  });

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final MedicineCatalogRepository medicineCatalogRepository;
  final InquiryRepository? inquiryRepository;
  final LocationRepository? locationRepository;
  final PrescriptionOcrRepository? prescriptionOcrRepository;
  final SavedMedicineRepository? savedMedicineRepository;
  final ServiceScopeRepository? serviceScopeRepository;
  final Duration entryTransitionDuration;
  final SymptomSearchRepository? symptomSearchRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription<AuthUser?>? _authSubscription;
  String? _nickname;

  @override
  void initState() {
    super.initState();
    _authSubscription = widget.authRepository.authStateChanges.listen(
      (_) {
        if (!mounted) return;
        setState(() {});
        _loadHistory();
      },
      onError: (Object error, StackTrace stackTrace) {
        // Keep the current screen while an offline session refresh is retried.
      },
    );
    _loadHistory();
    _loadNickname();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_confirmServiceScopeAfterEntry());
    });
  }

  Duration _homeRevealDelay(int index) => Duration(
    milliseconds:
        (widget.entryTransitionDuration > Duration.zero
            ? YakriMotion.routeReverse.inMilliseconds
            : 0) +
        index * YakriMotion.homeStaggerMs,
  );

  Future<void> _confirmServiceScopeAfterEntry() async {
    if (widget.entryTransitionDuration > Duration.zero) {
      await Future<void>.delayed(widget.entryTransitionDuration);
    }
    if (mounted) await _confirmServiceScope();
  }

  /// 서비스 경계 고지를 아직 확인하지 않았다면 팝업으로 직접 확인받는다.
  Future<void> _confirmServiceScope() async {
    final repository = widget.serviceScopeRepository;
    if (repository == null) return;
    if (await repository.isAcknowledged()) return;
    if (!mounted) return;
    if (await ServiceScopeDialog.show(context)) {
      await repository.markAcknowledged();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _openAccount() async {
    await Navigator.of(context).push<bool>(
      YakriRoute<bool>(
        builder: (_) => AccountScreen(
          authRepository: widget.authRepository,
          agreementRepository: widget.agreementRepository,
        ),
      ),
    );
    if (mounted) {
      setState(() {});
      _loadNickname();
    }
  }

  Future<void> _loadNickname() async {
    final repository = widget.authRepository;
    if (repository is! ProfileRepository || widget.authRepository.currentUser == null) return;
    try {
      final nickname = await (repository as ProfileRepository).fetchDisplayName();
      if (mounted) setState(() => _nickname = nickname.trim().isEmpty ? null : nickname.trim());
    } catch (_) {
      // The home remains usable when profile loading is temporarily unavailable.
    }
  }

  /// 홈은 설명이 아니라 상태를 먼저 보여준다. 진행 중인 문의가 있으면 그게 최상단이다.
  Future<List<InquiryHistoryEntry>>? _historyFuture;

  void _loadHistory() {
    final repository = widget.inquiryRepository;
    if (repository is! InquiryHistoryRepository) return;
    if (widget.authRepository.currentUser == null) {
      setState(() {
        _historyFuture = Future.value(const []);
      });
      return;
    }
    setState(() {
      _historyFuture = (repository as InquiryHistoryRepository).fetchOwnInquiryHistory();
    });
  }

  Future<void> _openHistory() async {
    if (widget.authRepository.currentUser == null) {
      await _openAccount();
      if (!mounted || widget.authRepository.currentUser == null) return;
    }
    final repository = widget.inquiryRepository;
    if (repository is! InquiryHistoryRepository) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('문의 기록은 Supabase 연결 후 확인할 수 있어요.')),
      );
      return;
    }
    final historyRepository = repository as InquiryHistoryRepository;
    await Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => InquiryHistoryScreen(
          repository: historyRepository,
          onRepeat: (entry) => Navigator.of(context).push(
            YakriRoute<void>(
              builder: (_) => MedicineSearchScreen(
                repository: const MockPharmacyRepository(),
                authRepository: widget.authRepository,
                agreementRepository: widget.agreementRepository,
                medicineCatalogRepository: widget.medicineCatalogRepository,
                initialMedicine: entry.medicineItems.firstOrNull?.displayName,
                inquiryRepository: widget.inquiryRepository,
                locationRepository: widget.locationRepository,
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted) _loadHistory();
  }

  Future<void> _openSettings() => Navigator.of(context).push(
    YakriRoute<void>(
      builder: (_) => SettingsScreen(
        authRepository: widget.authRepository,
        onOpenInquiryHistory: _openHistory,
        onFindPharmacy: _openNearbyPharmacies,
        agreementRepository: widget.agreementRepository,
        locationRepository: widget.locationRepository,
        savedMedicineRepository: widget.savedMedicineRepository,
      ),
    ),
  );

  void _openGuide() => Navigator.of(context).push<void>(
    YakriRoute<void>(
      builder: (_) => ServiceHelpScreen(
        guideMode: true,
        onSearchMedicine: _openSearch,
        onLookupPharmacy: widget.inquiryRepository is PharmacyGuideRepository
            ? _openPharmacyGuideLookup
            : null,
        onOpenHistory: _openHistory,
        onFindPharmacy: _openNearbyPharmacies,
      ),
    ),
  );

  void _openPharmacyGuideLookup() {
    final repository = widget.inquiryRepository as PharmacyGuideRepository;
    Navigator.of(context).push<void>(
      YakriRoute<void>(
        builder: (_) => PharmacyGuideLookupScreen(
          repository: repository,
          catalog: widget.medicineCatalogRepository,
        ),
      ),
    );
  }

  void _openWellness() => Navigator.of(context).push<void>(
    YakriRoute<void>(builder: (_) => WellnessScreen(onSearchPrescription: _openSearch)),
  );

  Future<void> _openSavedMedicines() async {
    final repository = widget.savedMedicineRepository;
    if (repository == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('기기 저장소를 준비하지 못했어요.')),
      );
      return;
    }
    await Navigator.of(context).push(
      YakriRoute<void>(builder: (_) => SavedMedicinesScreen(repository: repository)),
    );
  }

  Future<void> _withHistoryRefresh(Future<void> navigation) async {
    await navigation;
    if (mounted) _loadHistory();
  }

  void _openSearch({String? initialMedicine}) => _withHistoryRefresh(
    Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => MedicineSearchScreen(
          initialMedicine: initialMedicine,
          repository: const MockPharmacyRepository(),
          authRepository: widget.authRepository,
          agreementRepository: widget.agreementRepository,
          medicineCatalogRepository: widget.medicineCatalogRepository,
          inquiryRepository: widget.inquiryRepository,
          locationRepository: widget.locationRepository,
        ),
      ),
    ),
  );

  Future<void> _openNearbyPharmacies() => Navigator.of(context).push(
    YakriRoute<void>(
      builder: (_) => InquirySetupScreen.browse(
        repository: const MockPharmacyRepository(),
        authRepository: widget.authRepository,
        agreementRepository: widget.agreementRepository,
        inquiryRepository: widget.inquiryRepository,
        locationRepository: widget.locationRepository,
      ),
    ),
  );

  void _openPrescription() => _withHistoryRefresh(
    Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => widget.prescriptionOcrRepository == null
            ? PrescriptionReviewScreen(
                repository: const MockPharmacyRepository(),
                authRepository: widget.authRepository,
                agreementRepository: widget.agreementRepository,
                medicineCatalogRepository: widget.medicineCatalogRepository,
              )
            : PrescriptionFlowScreen(
                ocrRepository: widget.prescriptionOcrRepository!,
                medicineCatalogRepository: widget.medicineCatalogRepository,
                pharmacyRepository: const MockPharmacyRepository(),
                authRepository: widget.authRepository,
                agreementRepository: widget.agreementRepository,
                inquiryRepository: widget.inquiryRepository,
                locationRepository: widget.locationRepository,
              ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final en = context.l10n.localeName.startsWith('en');
    return Scaffold(
      appBar: YakriAppBar(
        context: context,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              Theme.of(context).brightness == Brightness.dark
                  ? 'assets/images/app_icon_dark.png'
                  : 'assets/images/app_icon_light.png',
              width: 30,
              height: 30,
              excludeFromSemantics: true,
            ),
            const SizedBox(width: 8),
            Text(context.l10n.appName, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('home-search-tab'),
            tooltip: context.l10n.searchTab,
            icon: const Icon(LucideIcons.search),
            onPressed: YakriButtonHaptics.tap(_openSearch),
          ),
          IconButton(
            key: const Key('account-button'),
            onPressed: YakriButtonHaptics.tap(_openAccount),
            tooltip: widget.authRepository.currentUser == null
                ? context.l10n.login
                : context.l10n.myAccount,
            icon: Icon(
              widget.authRepository.currentUser == null ? LucideIcons.user : LucideIcons.circleUser,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: AdaptiveBody(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 24, 0, 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.authRepository.currentUser != null) ...[
                            Text(
                              _nickname == null
                                  ? context.l10n.greeting
                                  : context.l10n.greetingNamed(_nickname!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: context.palette.textSecondary, fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                          ],
                          Text(
                            context.l10n.homeEyebrow,
                            style: TextStyle(
                              color: context.palette.accent,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          YakriHomeReveal(
                            delay: widget.entryTransitionDuration > Duration.zero
                                ? YakriMotion.routeReverse
                                : Duration.zero,
                            section: true,
                            child: Text(
                              context.l10n.homeTitle,
                              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                                height: 1.17,
                                letterSpacing: -1.3,
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          _ActiveInquiryBanner(
                            key: ValueKey('history-${widget.authRepository.currentUser?.id}'),
                            future: _historyFuture,
                            onOpen: _openHistory,
                          ),
                          YakriHomeReveal(
                            delay: _homeRevealDelay(0),
                            child: _SearchEntry(onTap: _openSearch),
                          ),
                          const SizedBox(height: 12),
                          YakriHomeReveal(
                            delay: _homeRevealDelay(1),
                            child: _ScanEntry(onTap: _openPrescription),
                          ),
                          const SizedBox(height: 12),
                          YakriHomeReveal(
                            delay: _homeRevealDelay(2),
                            child: _ScanEntry(
                              label: context.l10n.nearbyPharmacies,
                              icon: LucideIcons.mapPin,
                              buttonKey: const Key('nearby-pharmacies-button'),
                              surfaceKey: const Key('nearby-pharmacies-surface'),
                              onTap: _openNearbyPharmacies,
                            ),
                          ),
                        ],
                      ),
                      YakriHomeReveal(
                        delay: _homeRevealDelay(3),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 32),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    context.l10n.myActivity,
                                    style: Theme.of(context).textTheme.titleLarge,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final stacked =
                                    constraints.maxWidth < 350 ||
                                    MediaQuery.textScalerOf(context).scale(1) > 1.4;
                                final saved = _ActivityTile(
                                  key: const Key('saved-medicines-button'),
                                  icon: LucideIcons.pill,
                                  title: context.l10n.savedMedicines,
                                  description: context.l10n.savedMedicinesHint,
                                  onTap: _openSavedMedicines,
                                );
                                final history = _ActivityTile(
                                  key: const Key('inquiry-history-button'),
                                  icon: LucideIcons.history,
                                  title: context.l10n.inquiryHistory,
                                  description: context.l10n.inquiryHistoryHint,
                                  onTap: _openHistory,
                                );
                                if (stacked) {
                                  return Column(
                                    children: [saved, const SizedBox(height: 12), history],
                                  );
                                }
                                return Row(
                                  children: [
                                    Expanded(child: saved),
                                    const SizedBox(width: 12),
                                    Expanded(child: history),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  key: const Key('home-yakri-guide'),
                                  onPressed: _openGuide,
                                  icon: const Icon(Icons.chat_bubble_outline),
                                  label: Text(en ? 'YakRi Guide' : '약리 길잡이'),
                                ),
                                OutlinedButton.icon(
                                  key: const Key('home-wellness-products'),
                                  onPressed: _openWellness,
                                  icon: const Icon(Icons.shopping_bag_outlined),
                                  label: Text(en ? 'Wellness products' : '생활케어 상품'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: _QuickDock(
        onNearby: _openNearbyPharmacies,
        onHistory: _openHistory,
        onSettings: _openSettings,
      ),
    );
  }
}

class _SearchEntry extends StatelessWidget {
  const _SearchEntry({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      key: const Key('direct-search-surface'),
      color: palette.surface,
      borderRadius: BorderRadius.circular(YakriRadius.xl),
      child: InkWell(
        enableFeedback: false,
        key: const Key('direct-search-button'),
        onTap: YakriButtonHaptics.tap(onTap),
        borderRadius: BorderRadius.circular(YakriRadius.xl),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          decoration: BoxDecoration(
            border: Border.all(color: palette.border),
            borderRadius: BorderRadius.circular(YakriRadius.xl),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.search, color: palette.accent, size: 26),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.searchByName, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 3),
                    Text(
                      context.l10n.searchByNameHint,
                      style: TextStyle(color: palette.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(LucideIcons.arrowUpRight, color: palette.textSecondary, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanEntry extends StatelessWidget {
  const _ScanEntry({
    required this.onTap,
    this.label,
    this.icon = LucideIcons.camera,
    this.buttonKey = const Key('prescription-search-button'),
    this.surfaceKey = const Key('prescription-search-surface'),
  });
  final String? label;
  final IconData icon;
  final Key buttonKey, surfaceKey;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      key: surfaceKey,
      color: palette.surface,
      borderRadius: BorderRadius.circular(YakriRadius.xl),
      child: InkWell(
        enableFeedback: false,
        key: buttonKey,
        onTap: YakriButtonHaptics.tap(onTap),
        borderRadius: BorderRadius.circular(YakriRadius.xl),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 19),
          decoration: BoxDecoration(
            border: Border.all(color: palette.border),
            borderRadius: BorderRadius.circular(YakriRadius.xl),
          ),
          child: Row(
            children: [
              Icon(icon, size: 24, color: palette.accent),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label ?? context.l10n.searchPrescription,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Icon(
                LucideIcons.arrowRight,
                size: 20,
                color: palette.accent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(YakriRadius.lg),
      child: InkWell(
        enableFeedback: false,
        onTap: YakriButtonHaptics.tap(onTap),
        borderRadius: BorderRadius.circular(YakriRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            border: Border.all(color: palette.border),
            borderRadius: BorderRadius.circular(YakriRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 23, color: palette.accent),
              const SizedBox(height: 20),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 3),
              Text(description, style: TextStyle(color: palette.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickDock extends StatelessWidget {
  const _QuickDock({
    required this.onNearby,
    required this.onHistory,
    required this.onSettings,
  });

  final VoidCallback onNearby;
  final VoidCallback onHistory;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // The dock extends into the safe area while its padded controls stay
    // above the home indicator.
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final dockBottomGap = bottomInset > 16 ? bottomInset / 2 : 8.0;
    return SafeArea(
      top: false,
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, dockBottomGap),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: YakriGlassSurface(
              borderRadius: BorderRadius.circular(30),
              showShadow: true,
              child: Material(
                color: Colors.transparent,
                child: Row(
                  children: [
                    _DockItem(
                      icon: LucideIcons.house,
                      label: context.l10n.homeTab,
                      selected: true,
                      color: palette.accent,
                    ),
                    _DockItem(
                      key: const Key('home-nearby-tab'),
                      icon: LucideIcons.mapPin,
                      label: context.l10n.homeNearbyTab,
                      onTap: onNearby,
                    ),
                    _DockItem(
                      key: const Key('home-history-tab'),
                      icon: LucideIcons.history,
                      label: context.l10n.historyTab,
                      onTap: onHistory,
                    ),
                    _DockItem(
                      key: const Key('home-settings-button'),
                      icon: LucideIcons.settings,
                      label: context.l10n.settings,
                      onTap: onSettings,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.icon,
    required this.label,
    this.onTap,
    this.selected = false,
    this.color,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final activeColor = color ?? (selected ? palette.accent : palette.textSecondary);
    return Expanded(
      child: InkWell(
        enableFeedback: false,
        onTap: YakriButtonHaptics.tap(onTap),
        borderRadius: BorderRadius.circular(26),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 21, color: activeColor),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: activeColor,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 진행 중인 문의가 있을 때만 보이는 띠. 없으면 자리를 차지하지 않는다.
class _ActiveInquiryBanner extends StatelessWidget {
  const _ActiveInquiryBanner({required this.future, required this.onOpen, super.key});

  final Future<List<InquiryHistoryEntry>>? future;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final pending = future;
    if (pending == null) return const SizedBox.shrink();

    return FutureBuilder<List<InquiryHistoryEntry>>(
      future: pending,
      builder: (context, snapshot) {
        final entries = snapshot.data;
        if (entries == null) return const SizedBox.shrink();

        final now = DateTime.now();
        final active = entries
            .where(
              (entry) =>
                  entry.record.status == InquiryStatus.open && entry.record.expiresAt.isAfter(now),
            )
            .firstOrNull;
        if (active == null) return const SizedBox.shrink();

        final palette = context.palette;
        final remaining = active.record.expiresAt.difference(now);
        final minutes = remaining.inMinutes;
        final medicine = active.medicineItems.firstOrNull?.displayName ?? '문의한 약품';

        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Material(
            color: palette.band,
            borderRadius: BorderRadius.circular(YakriRadius.lg),
            child: InkWell(
              enableFeedback: false,
              onTap: YakriButtonHaptics.tap(onOpen),
              borderRadius: BorderRadius.circular(YakriRadius.lg),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(LucideIcons.hourglass, color: palette.accent, size: 22),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '응답을 기다리는 중',
                            style: TextStyle(
                              color: palette.onBandMuted,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            medicine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.onBand,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '약국 ${active.record.targetCount}곳 · '
                            '${minutes < 1 ? '곧 만료' : '$minutes분 남음'}',
                            style: TextStyle(
                              color: palette.onBandMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.arrowRight,
                      size: 18,
                      color: palette.onBandMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
