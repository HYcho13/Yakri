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
import 'package:yakri_patient/ui/core/widgets/yakri_mark.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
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
        agreementRepository: widget.agreementRepository,
        locationRepository: widget.locationRepository,
        savedMedicineRepository: widget.savedMedicineRepository,
      ),
    ),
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
    final palette = context.palette;
    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: YakriAppBar(
        context: context,
        title: YakriWordmark(name: context.l10n.appName),
        actions: [
          IconButton(
            key: const Key('home-top-search-button'),
            onPressed: YakriButtonHaptics.tap(_openSearch),
            tooltip: context.l10n.searchByName,
            style: IconButton.styleFrom(backgroundColor: Colors.transparent),
            icon: const Icon(LucideIcons.search),
          ),
          IconButton(
            key: const Key('account-button'),
            onPressed: YakriButtonHaptics.tap(_openAccount),
            tooltip: widget.authRepository.currentUser == null
                ? context.l10n.login
                : context.l10n.myAccount,
            style: IconButton.styleFrom(backgroundColor: Colors.transparent),
            icon: Icon(
              widget.authRepository.currentUser == null ? LucideIcons.user : LucideIcons.circleUser,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: AdaptiveBody(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.authRepository.currentUser != null) ...[
                  Text(
                    _nickname == null
                        ? context.l10n.greeting
                        : context.l10n.greetingNamed(_nickname!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: palette.textSecondary, fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  context.l10n.homeEyebrow,
                  style: TextStyle(
                    color: palette.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                YakriHomeReveal(
                  delay: widget.entryTransitionDuration > Duration.zero
                      ? YakriMotion.routeReverse
                      : Duration.zero,
                  section: true,
                  child: Text(
                    context.l10n.homeTitle,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                      letterSpacing: -.9,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _ActiveInquiryCard(
                  key: ValueKey('history-${widget.authRepository.currentUser?.id}'),
                  future: _historyFuture,
                  onOpen: _openHistory,
                ),
                YakriHomeReveal(
                  delay: _homeRevealDelay(0),
                  child: YakriSectionCard(
                    title: context.l10n.homeAskTitle,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SearchEntry(onTap: _openSearch),
                        const SizedBox(height: 10),
                        _RowEntry(
                          surfaceKey: const Key('prescription-search-surface'),
                          buttonKey: const Key('prescription-search-button'),
                          icon: LucideIcons.camera,
                          color: YakriColors.blue,
                          title: context.l10n.searchPrescription,
                          subtitle: context.l10n.homePhotoPrivacy,
                          onTap: _openPrescription,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                YakriHomeReveal(
                  delay: _homeRevealDelay(1),
                  child: YakriSectionCard(
                    title: context.l10n.homeShortcutsTitle,
                    child: _ShortcutGrid(
                      items: [
                        _Shortcut(
                          buttonKey: const Key('nearby-pharmacies-button'),
                          icon: LucideIcons.mapPin,
                          color: YakriColors.green,
                          label: context.l10n.nearbyShort,
                          onTap: _openNearbyPharmacies,
                        ),
                        _Shortcut(
                          buttonKey: const Key('saved-medicines-button'),
                          icon: LucideIcons.pill,
                          color: YakriColors.blue,
                          label: context.l10n.savedMedicines,
                          onTap: _openSavedMedicines,
                        ),
                        _Shortcut(
                          buttonKey: const Key('inquiry-history-button'),
                          icon: LucideIcons.clipboardList,
                          color: YakriColors.indigo,
                          label: context.l10n.inquiryHistory,
                          onTap: _openHistory,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _TabBar(
        onNearby: _openNearbyPharmacies,
        onHistory: _openHistory,
        onSettings: _openSettings,
      ),
    );
  }
}

/// 회색 채움 검색창 모양의 버튼. 누르면 약품 검색 화면으로 간다.
class _SearchEntry extends StatelessWidget {
  const _SearchEntry({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      key: const Key('direct-search-surface'),
      color: palette.surfaceMuted,
      borderRadius: BorderRadius.circular(YakriRadius.md),
      child: InkWell(
        enableFeedback: false,
        key: const Key('direct-search-button'),
        onTap: YakriButtonHaptics.tap(onTap),
        borderRadius: BorderRadius.circular(YakriRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(LucideIcons.search, color: palette.textSecondary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.l10n.homeSearchPlaceholder,
                  style: TextStyle(color: palette.textSecondary, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 회색 채움 행: 색 아이콘 + 제목/설명 + 꺾쇠.
class _RowEntry extends StatelessWidget {
  const _RowEntry({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    required this.buttonKey,
    required this.surfaceKey,
    this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Key buttonKey, surfaceKey;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      key: surfaceKey,
      color: palette.surfaceMuted,
      borderRadius: BorderRadius.circular(YakriRadius.md),
      child: InkWell(
        enableFeedback: false,
        key: buttonKey,
        onTap: YakriButtonHaptics.tap(onTap),
        borderRadius: BorderRadius.circular(YakriRadius.md),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              YakriIconBadge(icon: icon, color: color),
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
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: TextStyle(color: palette.textSecondary, fontSize: 13)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(LucideIcons.chevronRight, size: 18, color: palette.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _Shortcut {
  const _Shortcut({
    required this.buttonKey,
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final Key buttonKey;
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
}

/// 아이콘 3개를 한 줄에. 화면이 좁거나 글자가 크면 회색 행 목록으로 바꾼다.
class _ShortcutGrid extends StatelessWidget {
  const _ShortcutGrid({required this.items});

  final List<_Shortcut> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth < 300 || MediaQuery.textScalerOf(context).scale(1) > 1.4;
        if (stacked) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, item) in items.indexed) ...[
                if (index > 0) const SizedBox(height: 8),
                _RowEntry(
                  buttonKey: item.buttonKey,
                  surfaceKey: ValueKey('shortcut-surface-$index'),
                  icon: item.icon,
                  color: item.color,
                  title: item.label,
                  onTap: item.onTap,
                ),
              ],
            ],
          );
        }
        final palette = context.palette;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in items)
              Expanded(
                child: InkWell(
                  key: item.buttonKey,
                  enableFeedback: false,
                  onTap: YakriButtonHaptics.tap(item.onTap),
                  borderRadius: BorderRadius.circular(YakriRadius.md),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        YakriIconBadge(icon: item.icon, color: item.color, size: 52),
                        const SizedBox(height: 8),
                        Text(
                          item.label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// iOS 스타일 하단 탭바. 홈 외의 탭은 각 화면을 연다.
class _TabBar extends StatelessWidget {
  const _TabBar({required this.onNearby, required this.onHistory, required this.onSettings});

  final VoidCallback onNearby;
  final VoidCallback onHistory;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          child: Material(
            color: Colors.transparent,
            child: Row(
              children: [
                _TabItem(icon: LucideIcons.house, label: context.l10n.homeTab, selected: true),
                _TabItem(
                  key: const Key('home-nearby-tab'),
                  icon: LucideIcons.mapPin,
                  label: context.l10n.nearbyTab,
                  onTap: onNearby,
                ),
                _TabItem(
                  key: const Key('home-history-tab'),
                  icon: LucideIcons.clipboardList,
                  label: context.l10n.inquiryHistory,
                  onTap: onHistory,
                ),
                _TabItem(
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
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.label,
    this.onTap,
    this.selected = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.textPrimary : palette.textSecondary;
    return Expanded(
      child: Semantics(
        selected: selected,
        child: InkWell(
          enableFeedback: false,
          onTap: YakriButtonHaptics.tap(onTap),
          borderRadius: BorderRadius.circular(YakriRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 23, color: color),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 진행 중인 문의가 있을 때만 보이는 흰 카드. 없으면 자리를 차지하지 않는다.
class _ActiveInquiryCard extends StatelessWidget {
  const _ActiveInquiryCard({required this.future, required this.onOpen, super.key});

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
        final total = active.record.expiresAt.difference(active.record.createdAt);
        final left = total.inSeconds <= 0
            ? 0.0
            : (remaining.inSeconds / total.inSeconds).clamp(0.0, 1.0);
        final minutes = remaining.inMinutes;
        final medicine = active.medicineItems.firstOrNull?.displayName ?? '문의한 약품';

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            key: const Key('active-inquiry-card'),
            color: palette.surface,
            borderRadius: YakriRadius.cardAll,
            child: InkWell(
              enableFeedback: false,
              onTap: YakriButtonHaptics.tap(onOpen),
              borderRadius: YakriRadius.cardAll,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(color: palette.accent, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            context.l10n.activeInquiryWaiting,
                            style: TextStyle(
                              color: palette.accent,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          minutes < 1 ? '곧 만료' : '$minutes분 남음',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 13,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      medicine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(YakriRadius.pill),
                      child: LinearProgressIndicator(
                        value: left,
                        minHeight: 6,
                        backgroundColor: palette.surfaceMuted,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '약국 ${active.record.targetCount}곳에 문의함',
                            style: TextStyle(color: palette.textSecondary, fontSize: 13),
                          ),
                        ),
                        Text(
                          '응답 보기',
                          style: TextStyle(
                            color: palette.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Icon(LucideIcons.chevronRight, size: 16, color: palette.accent),
                      ],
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
