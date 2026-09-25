import 'dart:async';

import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/data/repositories/prescription_ocr_repository.dart';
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
  });

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final MedicineCatalogRepository medicineCatalogRepository;
  final InquiryRepository? inquiryRepository;
  final LocationRepository? locationRepository;
  final PrescriptionOcrRepository? prescriptionOcrRepository;
  final SavedMedicineRepository? savedMedicineRepository;
  final ServiceScopeRepository? serviceScopeRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription<AuthUser?>? _authSubscription;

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_confirmServiceScope());
    });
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
    if (mounted) setState(() {});
  }

  /// 홈은 설명이 아니라 상태를 먼저 보여준다. 진행 중인 문의가 있으면 그게 최상단이다.
  Future<List<InquiryHistoryEntry>>? _historyFuture;

  void _loadHistory() {
    final repository = widget.inquiryRepository;
    if (repository is! InquiryHistoryRepository) return;
    if (widget.authRepository.currentUser == null) return;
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

  void _openSearch() => Navigator.of(context).push(
    YakriRoute<void>(
      builder: (_) => MedicineSearchScreen(
        repository: const MockPharmacyRepository(),
        authRepository: widget.authRepository,
        agreementRepository: widget.agreementRepository,
        medicineCatalogRepository: widget.medicineCatalogRepository,
        inquiryRepository: widget.inquiryRepository,
        locationRepository: widget.locationRepository,
      ),
    ),
  );

  void _openPrescription() => Navigator.of(context).push(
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
              pharmacyRepository: const MockPharmacyRepository(),
              authRepository: widget.authRepository,
              agreementRepository: widget.agreementRepository,
              inquiryRepository: widget.inquiryRepository,
              locationRepository: widget.locationRepository,
            ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: YakriAppBar(
        context: context,
        title: const Text(
          'YakRi',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            key: const Key('account-button'),
            onPressed: _openAccount,
            tooltip: widget.authRepository.currentUser == null ? '로그인' : '내 계정',
            icon: Icon(
              widget.authRepository.currentUser == null ? LucideIcons.user : LucideIcons.circleUser,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, 24, 0, 32),
            children: [
              Text(
                '필요한 순간, 빠르게',
                style: TextStyle(
                  color: context.palette.accent,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '오늘 찾는 약이\n있으신가요?',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.17,
                  letterSpacing: -1.3,
                ),
              ),
              const SizedBox(height: 22),
              _ActiveInquiryBanner(
                future: _historyFuture,
                onOpen: _openHistory,
              ),
              _SearchEntry(onTap: _openSearch),
              const SizedBox(height: 12),
              _ScanEntry(onTap: _openPrescription),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('내 활동', style: Theme.of(context).textTheme.titleLarge),
                  Text('바로가기', style: TextStyle(color: context.palette.textSecondary)),
                ],
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked =
                      constraints.maxWidth < 350 || MediaQuery.textScalerOf(context).scale(1) > 1.4;
                  final saved = _ActivityTile(
                    key: const Key('saved-medicines-button'),
                    icon: LucideIcons.pill,
                    title: '복용 중인 약',
                    description: '저장한 약품',
                    onTap: _openSavedMedicines,
                  );
                  final history = _ActivityTile(
                    key: const Key('inquiry-history-button'),
                    icon: LucideIcons.history,
                    title: '문의 기록',
                    description: '약국 응답 확인',
                    onTap: _openHistory,
                  );
                  if (stacked) {
                    return Column(children: [saved, const SizedBox(height: 12), history]);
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
            ],
          ),
        ),
      ),
      bottomNavigationBar: _QuickDock(
        onSearch: _openSearch,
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
      color: palette.surface,
      borderRadius: BorderRadius.circular(YakriRadius.xl),
      child: InkWell(
        key: const Key('direct-search-button'),
        onTap: onTap,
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
                    Text('약품명으로 찾기', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 3),
                    Text('이름을 입력해 약품을 확인하세요', style: TextStyle(color: palette.textSecondary)),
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
  const _ScanEntry({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.navySoft,
      borderRadius: BorderRadius.circular(YakriRadius.xl),
      child: InkWell(
        key: const Key('prescription-search-button'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(YakriRadius.xl),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 19),
          child: Row(
            children: [
              Icon(LucideIcons.camera, size: 24, color: palette.accent),
              const SizedBox(width: 16),
              Expanded(child: Text('처방전 사진으로 찾기', style: Theme.of(context).textTheme.titleMedium)),
              Icon(LucideIcons.arrowRight, size: 20, color: palette.accent),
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
        onTap: onTap,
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
    required this.onSearch,
    required this.onHistory,
    required this.onSettings,
  });

  final VoidCallback onSearch;
  final VoidCallback onHistory;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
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
                      label: '홈',
                      selected: true,
                      color: palette.accent,
                    ),
                    _DockItem(icon: LucideIcons.search, label: '검색', onTap: onSearch),
                    _DockItem(icon: LucideIcons.history, label: '기록', onTap: onHistory),
                    _DockItem(
                      key: const Key('home-settings-button'),
                      icon: LucideIcons.settings,
                      label: '설정',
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
        onTap: onTap,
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
  const _ActiveInquiryBanner({required this.future, required this.onOpen});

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
              onTap: onOpen,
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
