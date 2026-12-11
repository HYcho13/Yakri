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
import 'package:yakri_patient/ui/core/widgets/yakri_mark.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yakri_patient/data/repositories/saved_pharmacy_repository.dart';
import 'package:yakri_patient/data/repositories/shop_catalog.dart';
import 'package:yakri_patient/domain/models/shop.dart';
import 'package:yakri_patient/ui/core/widgets/saved_pharmacy_scope.dart';
import 'package:yakri_patient/ui/features/history/views/records_screen.dart';
import 'package:yakri_patient/ui/features/shop/views/category_screen.dart';
import 'package:yakri_patient/ui/features/shop/widgets/shop_widgets.dart';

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
    this.previewMode = false,
    this.onExitPreview,
    this.pharmacyDirectoryRepository,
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

  /// 로그인 없이 "건너뛰기"로 들어온 둘러보기 모드.
  final bool previewMode;
  final VoidCallback? onExitPreview;

  /// 둘러보기 모드에서 약국찾기에 보여줄 예시 약국 목록.
  final PharmacyDirectoryRepository? pharmacyDirectoryRepository;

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
    await Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => RecordsScreen(
          historyRepository: repository is InquiryHistoryRepository
              ? repository as InquiryHistoryRepository
              : null,
          onRepeat: (entry) => _openSearch(
            initialMedicine: entry.medicineItems.firstOrNull?.displayName,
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
        directoryRepository: widget.pharmacyDirectoryRepository,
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

  SavedPharmacyRepository? _savedPharmacyRepository;
  SavedPharmacy? _regular;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = SavedPharmacyScope.maybeOf(context);
    if (repository != _savedPharmacyRepository) {
      _savedPharmacyRepository = repository;
      _loadRegularPharmacy();
    }
  }

  Future<void> _loadRegularPharmacy() async {
    final repository = _savedPharmacyRepository;
    if (repository == null) return;
    try {
      final saved = await repository.load();
      if (mounted) setState(() => _regular = saved);
    } catch (_) {
      // 단골 약국을 못 불러와도 홈의 나머지는 그대로 쓸 수 있다.
    }
  }

  ShopPharmacy? get _regularShop => _regular == null
      ? null
      : ShopCatalog.pharmacyById(_regular!.id) ?? ShopCatalog.pharmacyByName(_regular!.name);

  Future<void> _openNearbyAndRefresh() async {
    await _openNearbyPharmacies();
    if (mounted) _loadRegularPharmacy();
  }

  void _openCategory({String? categoryId, ShopPharmacy? pharmacy}) => Navigator.of(context).push(
    YakriRoute<void>(
      builder: (_) => CategoryScreen(
        initialCategoryId: categoryId,
        pharmacy: pharmacy,
        preferredPharmacy: _regularShop,
        onAskMedicine: (query) => _openSearch(initialMedicine: query),
      ),
    ),
  );

  Future<void> _callRegular(ShopPharmacy pharmacy) async {
    final opened = await launchUrl(Uri(scheme: 'tel', path: pharmacy.phone));
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('전화 앱을 열지 못했어요. ${pharmacy.phone}로 걸어 주세요.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final signedIn = widget.authRepository.currentUser != null;
    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: YakriAppBar(
        context: context,
        title: YakriWordmark(name: context.l10n.appName),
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
            tooltip: signedIn ? context.l10n.myAccount : context.l10n.login,
            style: IconButton.styleFrom(backgroundColor: Colors.transparent),
            icon: Icon(signedIn ? LucideIcons.circleUser : LucideIcons.user),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: AdaptiveBody(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('home-yakri-guide'),
                      onPressed: _openGuide,
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: Text(
                        context.l10n.localeName.startsWith('en') ? 'YakRi Guide' : '약리 길잡이',
                      ),
                    ),
                    OutlinedButton.icon(
                      key: const Key('home-wellness-products'),
                      onPressed: _openWellness,
                      icon: const Icon(Icons.shopping_bag_outlined),
                      label: Text(
                        context.l10n.localeName.startsWith('en') ? 'Wellness products' : '생활케어 상품',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (widget.previewMode) ...[
                  _PreviewBanner(onExit: widget.onExitPreview),
                  const SizedBox(height: 12),
                ] else if (signedIn) ...[
                  Text(
                    _nickname == null
                        ? context.l10n.greeting
                        : context.l10n.greetingNamed(_nickname!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: palette.textSecondary, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                ],
                YakriHomeReveal(
                  delay: widget.entryTransitionDuration > Duration.zero
                      ? YakriMotion.routeReverse
                      : Duration.zero,
                  section: true,
                  child: _PromoBanner(
                    slides: [
                      _PromoSlide(
                        title: '주변 약국에\n한 번에 물어보세요',
                        action: '약 이름만 고르면 돼요',
                        emoji: '🏪',
                        onTap: _openSearch,
                      ),
                      _PromoSlide(
                        title: '건강식품·마스크는\n미리 결제하고 받아요',
                        action: '상황별 상품 보기',
                        emoji: '🛍️',
                        onTap: () => _openCategory(categoryId: 'season'),
                      ),
                      _PromoSlide(
                        title: '처방전 사진은\n기기 밖으로 나가지 않아요',
                        action: '사진으로 찾기',
                        emoji: '📄',
                        onTap: _openPrescription,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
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
                  child: _RegularPharmacyCard(
                    pharmacy: _regular,
                    shop: _regularShop,
                    onChoose: _openNearbyAndRefresh,
                    onAsk: _openSearch,
                    onCall: _callRegular,
                    onShop: (pharmacy) => _openCategory(pharmacy: pharmacy),
                    onInfo: _openNearbyAndRefresh,
                  ),
                ),
                const SizedBox(height: 12),
                YakriHomeReveal(
                  delay: _homeRevealDelay(2),
                  child: YakriSectionCard(
                    title: '상황별로 찾아보기',
                    child: _CategoryGrid(onOpen: (id) => _openCategory(categoryId: id)),
                  ),
                ),
                const SizedBox(height: 12),
                YakriHomeReveal(
                  delay: _homeRevealDelay(3),
                  child: YakriSectionCard(
                    title: context.l10n.homeShortcutsTitle,
                    child: _ShortcutGrid(
                      items: [
                        _Shortcut(
                          buttonKey: const Key('nearby-pharmacies-button'),
                          icon: LucideIcons.mapPin,
                          color: YakriColors.green,
                          label: context.l10n.nearbyShort,
                          onTap: _openNearbyAndRefresh,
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
                          label: context.l10n.recordsTab,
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
        onNearby: _openNearbyAndRefresh,
        onHistory: _openHistory,
        onSettings: _openSettings,
      ),
    );
  }
}

/// 둘러보기 모드 안내. 누르면 로그인 화면으로 돌아간다.
class _PreviewBanner extends StatelessWidget {
  const _PreviewBanner({this.onExit});
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      key: const Key('preview-banner'),
      color: palette.accent.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(YakriRadius.md),
      child: InkWell(
        enableFeedback: false,
        borderRadius: BorderRadius.circular(YakriRadius.md),
        onTap: YakriButtonHaptics.tap(onExit),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(LucideIcons.info, size: 18, color: palette.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '둘러보는 중이에요 · 예시 데이터로 보여드려요',
                  style: TextStyle(
                    color: palette.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '로그인 ›',
                style: TextStyle(color: palette.accent, fontSize: 13, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromoSlide {
  const _PromoSlide({
    required this.title,
    required this.action,
    required this.emoji,
    required this.onTap,
  });
  final String title, action, emoji;
  final VoidCallback onTap;
}

/// 홈 상단 광고판. 옆으로 넘기고, 누르면 해당 기능으로 간다.
class _PromoBanner extends StatefulWidget {
  const _PromoBanner({required this.slides});
  final List<_PromoSlide> slides;

  @override
  State<_PromoBanner> createState() => _PromoBannerState();
}

class _PromoBannerState extends State<_PromoBanner> {
  final _controller = PageController();
  var _page = 0;

  static const _background = Color(0xFF3A3F47);
  static const _muted = Color(0xFFC9CED6);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return SizedBox(
      key: const Key('home-promo-banner'),
      height: 124 * scale,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            PageView(
              controller: _controller,
              onPageChanged: (page) => setState(() => _page = page),
              children: [
                for (final slide in widget.slides)
                  Material(
                    color: _background,
                    child: InkWell(
                      enableFeedback: false,
                      onTap: YakriButtonHaptics.tap(slide.onTap),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    slide.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      height: 1.35,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${slide.action} ›',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(color: _muted, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            ExcludeSemantics(
                              child: Text(slide.emoji, style: const TextStyle(fontSize: 52)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Positioned(
              right: 14,
              bottom: 12,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .35),
                    borderRadius: BorderRadius.circular(YakriRadius.pill),
                  ),
                  child: Text(
                    '${_page + 1} / ${widget.slides.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 11),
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

/// 내 단골 약국 카드. 없으면 약국찾기에서 정하도록 안내한다.
/// 세 버튼이 한 줄에 들어가도록 좌우 여백을 줄인 외곽선 버튼.
final _compactButton = OutlinedButton.styleFrom(
  padding: const EdgeInsets.symmetric(horizontal: 4),
  minimumSize: const Size(0, 48),
);

class _RegularPharmacyCard extends StatelessWidget {
  const _RegularPharmacyCard({
    required this.pharmacy,
    required this.shop,
    required this.onChoose,
    required this.onAsk,
    required this.onCall,
    required this.onShop,
    required this.onInfo,
  });

  final SavedPharmacy? pharmacy;
  final ShopPharmacy? shop;
  final VoidCallback onChoose, onAsk, onInfo;
  final ValueChanged<ShopPharmacy> onCall, onShop;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final saved = pharmacy;
    if (saved == null) {
      return YakriSectionCard(
        key: const Key('regular-pharmacy-empty'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const YakriIconBadge(icon: LucideIcons.star, color: YakriColors.yellow),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '단골 약국을 정해 보세요',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '약국찾기에서 저장하면 홈에서 바로 문의할 수 있어요',
                        style: TextStyle(color: palette.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              key: const Key('regular-pharmacy-choose'),
              onPressed: YakriButtonHaptics.tap(onChoose),
              child: const Text('약국찾기에서 고르기'),
            ),
          ],
        ),
      );
    }
    final info = shop;
    return YakriSectionCard(
      key: const Key('regular-pharmacy-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.star, size: 14, color: palette.warning),
              const SizedBox(width: 4),
              Text(
                '내 단골 약국',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const YakriIconBadge(icon: LucideIcons.store, color: YakriColors.blue),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      saved.name,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (info != null)
                      Text(
                        '${info.hours} · ${info.distanceMeters < 1000 ? '${info.distanceMeters}m' : '${(info.distanceMeters / 1000).toStringAsFixed(1)}km'}',
                        style: TextStyle(color: palette.textSecondary, fontSize: 13),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (info?.news case final news?) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
              decoration: BoxDecoration(
                color: palette.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '소식',
                    style: TextStyle(
                      color: palette.warning,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(news, style: TextStyle(color: palette.textSecondary, fontSize: 13)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('regular-pharmacy-ask'),
                  style: _compactButton,
                  onPressed: YakriButtonHaptics.tap(onAsk),
                  child: const Text('재고 문의', maxLines: 1),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  key: const Key('regular-pharmacy-call'),
                  style: _compactButton,
                  onPressed: YakriButtonHaptics.tap(info == null ? onInfo : () => onCall(info)),
                  child: Text(info == null ? '약국 정보' : '전화', maxLines: 1),
                ),
              ),
              if (info != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    key: const Key('regular-pharmacy-shop'),
                    style: _compactButton,
                    onPressed: YakriButtonHaptics.tap(() => onShop(info)),
                    child: const Text('픽업 상품', maxLines: 1),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// 상황별 카테고리 4×2 격자.
class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.onOpen});
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 300 || large ? 2 : 4;
        final width = (constraints.maxWidth - (columns - 1) * 6) / columns;
        return Wrap(
          spacing: 6,
          runSpacing: 16,
          children: [
            for (final category in ShopCatalog.categories)
              SizedBox(
                width: width,
                child: InkWell(
                  key: Key('home-category-${category.id}'),
                  enableFeedback: false,
                  borderRadius: BorderRadius.circular(YakriRadius.md),
                  onTap: YakriButtonHaptics.tap(() => onOpen(category.id)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExcludeSemantics(
                          child: Container(
                            width: 56,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: categoryTint(context, category),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(category.emoji, style: const TextStyle(fontSize: 28)),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          category.name,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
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
                  label: context.l10n.recordsTab,
                  onTap: onHistory,
                ),
                _TabItem(
                  key: const Key('home-settings-button'),
                  icon: LucideIcons.circleUser,
                  label: context.l10n.myInfoTab,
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
