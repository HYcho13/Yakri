import 'package:flutter/rendering.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/ui/features/search/views/demo_inquiry_screen.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/features/search/view_models/pharmacy_directory_view_model.dart';
import 'package:yakri_patient/ui/features/search/widgets/pharmacy_response_map.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_content_switcher.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/data/repositories/pharmacy_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/auth/inquiry_access_gate.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_screen.dart';
import 'package:yakri_patient/ui/features/search/views/live_inquiry_screen.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

enum InquirySetupStage { medicine, location, radius }

class InquirySetupScreen extends StatefulWidget {
  const InquirySetupScreen({
    required this.medicineName,
    required this.repository,
    required this.authRepository,
    required this.agreementRepository,
    super.key,
    this.participantCounts = const {1000: 5, 2000: 9, 3000: 14},
    this.inquiryRepository,
    this.locationRepository,
    this.medicineItems,
  }) : browseOnly = false;

  const InquirySetupScreen.browse({
    required this.repository,
    required this.authRepository,
    required this.agreementRepository,
    this.inquiryRepository,
    this.locationRepository,
    super.key,
  }) : browseOnly = true,
       medicineName = '',
       medicineItems = const [],
       participantCounts = const {};

  final bool browseOnly;

  final String medicineName;
  final PharmacyRepository repository;
  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final Map<int, int> participantCounts;
  final InquiryRepository? inquiryRepository;
  final LocationRepository? locationRepository;
  final List<InquiryMedicineItem>? medicineItems;

  @override
  State<InquirySetupScreen> createState() => _InquirySetupScreenState();
}

class _InquirySetupScreenState extends State<InquirySetupScreen> {
  InquirySetupStage _stage = InquirySetupStage.medicine;
  int _radiusMeters = 1000;
  bool _isSubmitting = false;
  bool _isLocating = false;
  bool _checkingPermission = false;
  bool _skipLocationBack = false;
  EphemeralLocation? _location;
  String? _selectedPharmacyId;
  String? _locationError;
  late Map<int, int> _participantCounts;
  PharmacyDirectoryViewModel? _directory;

  List<InquiryMedicineItem> get _medicineItems =>
      widget.medicineItems ?? [InquiryMedicineItem(displayName: widget.medicineName)];

  int get _participantCount => _participantCounts[_radiusMeters] ?? 0;

  @override
  void initState() {
    super.initState();
    if (widget.browseOnly) _stage = InquirySetupStage.location;
    if (widget.browseOnly) {
      _checkingPermission = widget.locationRepository is LocationPermissionReader;
      WidgetsBinding.instance.addPostFrameCallback((_) => _continueToLocation());
    }
    _participantCounts = Map.of(widget.participantCounts);
    final repository = widget.inquiryRepository;
    if (repository is PharmacyDirectoryRepository) {
      _directory = PharmacyDirectoryViewModel(repository as PharmacyDirectoryRepository)
        ..addListener(_refreshDirectory);
    }
  }

  void _refreshDirectory() {
    if (mounted) {
      setState(() {
        if (_directory?.isLoading == false &&
            !(_directory?.pharmacies.any((p) => p.id == _selectedPharmacyId) ?? false)) {
          _selectedPharmacyId = null;
        }
      });
    }
  }

  @override
  void dispose() {
    _directory?.removeListener(_refreshDirectory);
    _directory?.dispose();
    super.dispose();
  }

  void _reloadDirectory() {
    final location = _location;
    if (location != null) _directory?.load(location, _radiusMeters);
  }

  void _goTo(InquirySetupStage stage) => setState(() => _stage = stage);

  Future<void> _continueToLocation() async {
    final repository = widget.locationRepository;
    if (repository is LocationPermissionReader) {
      if (mounted) setState(() => _checkingPermission = true);
      try {
        final allowed = await (repository as LocationPermissionReader).hasLocationPermission();
        if (!mounted) return;
        if (allowed) {
          _skipLocationBack = true;
          _goTo(InquirySetupStage.radius);
          await _useCurrentLocation();
          return;
        }
        if (repository is LocationPermissionPromptReader &&
            await (repository as LocationPermissionPromptReader).needsLocationPermissionPrompt()) {
          if (!mounted) return;
          _goTo(InquirySetupStage.location);
          setState(() => _checkingPermission = false);
          // Display the purpose notice before asking the OS for first-use consent.
          await WidgetsBinding.instance.endOfFrame;
          if (mounted) await _useCurrentLocation();
          return;
        }
      } catch (_) {
        if (!mounted) return;
      } finally {
        if (mounted) setState(() => _checkingPermission = false);
      }
    }
    if (mounted) _goTo(InquirySetupStage.location);
  }

  Future<void> _useCurrentLocation() async {
    final repository = widget.locationRepository;
    if (repository == null) {
      if (widget.browseOnly) {
        setState(() => _locationError = '위치 서비스를 연결하지 못했어요. 잠시 후 다시 시도해 주세요.');
        return;
      }
      _goTo(InquirySetupStage.radius);
      return;
    }
    setState(() {
      _isLocating = true;
      _locationError = null;
    });
    try {
      final location = await repository.currentLocation();
      _skipLocationBack = true;
      await _applyLocation(location);
    } on LocationRepositoryException catch (error) {
      if (!mounted) return;
      setState(() {
        _locationError = error.message;
        _stage = InquirySetupStage.location;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _stage = InquirySetupStage.location;
          _locationError = '현재 위치를 확인하지 못했어요. 주소로 설정해 주세요.';
        });
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _useAddress() async {
    final repository = widget.locationRepository;
    final selected = await showModalBottomSheet<LocationSearchResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _InquiryAddressSheet(repository: repository),
    );
    if (selected == null || !mounted) return;
    if (repository == null) {
      _goTo(InquirySetupStage.radius);
      return;
    }
    setState(() {
      _isLocating = true;
      _locationError = null;
    });
    try {
      await _applyLocation(selected.location);
    } on LocationRepositoryException catch (error) {
      if (!mounted) return;
      setState(() => _locationError = error.message);
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _applyLocation(EphemeralLocation location) async {
    _selectedPharmacyId = null;
    _location = location;
    _directory?.loadAll(location, _radiusMeters);
    final repository = widget.inquiryRepository;
    if (repository == null || widget.browseOnly) {
      _goTo(InquirySetupStage.radius);
      return;
    }

    try {
      final counts = await Future.wait([
        for (final radius in const [1000, 2000, 3000])
          repository.countNearbyParticipatingPharmacies(
            location: location,
            radiusMeters: radius,
          ),
      ]);
      if (!mounted) return;
      setState(() {
        _participantCounts = {
          for (var index = 0; index < counts.length; index++)
            const [1000, 2000, 3000][index]: counts[index],
        };
        _stage = InquirySetupStage.radius;
      });
    } on InquiryRepositoryException catch (error) {
      if (!mounted) return;
      setState(() {
        _location = null;
        _locationError = error.message;
        _stage = InquirySetupStage.location;
      });
    }
  }

  Future<void> _sendInquiry() async {
    if (widget.browseOnly ||
        _isSubmitting ||
        _participantCount == 0 ||
        _medicineItems.any((item) => item.productCode?.trim().isNotEmpty != true)) {
      return;
    }
    setState(() => _isSubmitting = true);

    final canContinue = await ensureInquiryAccess(
      context: context,
      authRepository: widget.authRepository,
      agreementRepository: widget.agreementRepository,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (!canContinue) return;

    final inquiryRepository = widget.inquiryRepository;
    final location = _location;
    if (inquiryRepository is DemoInquiryRepository && location != null) {
      final pharmacies = _directory?.pharmacies ?? [];
      if (pharmacies.isEmpty || !pharmacies.any((p) => p.id == _selectedPharmacyId)) {
        _reloadDirectory();
        return;
      }
      await Navigator.of(context).push(
        YakriRoute<void>(
          builder: (_) => DemoInquiryScreen(
            repository: inquiryRepository as DemoInquiryRepository,
            draft: InquiryDraft(
              medicineItems: _medicineItems,
              radiusMeters: _radiusMeters,
              location: location,
            ),
            pharmacies: pharmacies,
            initialPharmacyId: _selectedPharmacyId,
            onChooseAnotherPharmacy: () {
              if (mounted) setState(() => _selectedPharmacyId = null);
            },
          ),
        ),
      );
      return;
    }
    if (inquiryRepository != null && location != null) {
      await Navigator.of(context).push(
        YakriRoute<void>(
          builder: (_) => LiveInquiryScreen(
            draft: InquiryDraft(
              medicineItems: _medicineItems,
              radiusMeters: _radiusMeters,
              location: location,
            ),
            repository: inquiryRepository,
          ),
        ),
      );
      return;
    }

    await Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => InquiryScreen(
          medicineName: widget.medicineName,
          repository: widget.repository,
          radiusMeters: _radiusMeters,
          targetCount: _participantCount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _stage == InquirySetupStage.medicine || widget.browseOnly,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        setState(() {
          _stage = switch (_stage) {
            InquirySetupStage.radius =>
              _skipLocationBack ? InquirySetupStage.medicine : InquirySetupStage.location,
            InquirySetupStage.location => InquirySetupStage.medicine,
            InquirySetupStage.medicine => InquirySetupStage.medicine,
          };
        });
      },
      child: Scaffold(
        appBar: YakriAppBar(
          context: context,
          title: Text(switch (_stage) {
            InquirySetupStage.medicine => '문의 내용 확인',
            InquirySetupStage.location => _checkingPermission ? '주변 약국 찾기' : '위치 사용 안내',
            InquirySetupStage.radius => '주변 약국 찾기',
          }),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: YakriContentSwitcher(
                  child: _checkingPermission || (_isLocating && _stage == InquirySetupStage.radius)
                      ? const Center(
                          key: ValueKey('location-progress'),
                          child: CircularProgressIndicator(),
                        )
                      : switch (_stage) {
                          InquirySetupStage.medicine => _MedicineConfirmation(
                            key: const ValueKey('inquiry-medicine-stage'),
                            medicineItems: _medicineItems,
                            onContinue: _continueToLocation,
                          ),
                          InquirySetupStage.location => _LocationExplanation(
                            key: const ValueKey('inquiry-location-stage'),
                            browseOnly: widget.browseOnly,
                            onAllow: _useCurrentLocation,
                            onUseAddress: _useAddress,
                            isLoading: _isLocating,
                            errorMessage: _locationError,
                          ),
                          InquirySetupStage.radius => _RadiusSelection(
                            key: const ValueKey('inquiry-radius-stage'),
                            demoMode: widget.inquiryRepository is DemoInquiryRepository,
                            browseOnly: widget.browseOnly,
                            selectedPharmacyId: _selectedPharmacyId,
                            onPharmacySelected: (pharmacy) =>
                                setState(() => _selectedPharmacyId = pharmacy?.id),
                            selectedRadius: _radiusMeters,
                            participantCounts: _participantCounts,
                            isSubmitting: _isSubmitting,
                            directory: _directory,
                            onReloadDirectory: _reloadDirectory,
                            onChangeLocation: () => _goTo(InquirySetupStage.location),
                            onSelected: (radius) {
                              setState(() {
                                _radiusMeters = radius;
                                _selectedPharmacyId = null;
                              });
                              _reloadDirectory();
                            },
                            onSubmit: _sendInquiry,
                          ),
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MedicineConfirmation extends StatelessWidget {
  const _MedicineConfirmation({
    required this.medicineItems,
    required this.onContinue,
    super.key,
  });

  final List<InquiryMedicineItem> medicineItems;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return AdaptiveBody(
      child: ListView(
        padding: const EdgeInsets.only(top: 20, bottom: 32),
        children: [
          const _Eyebrow('STEP 1 · 약품 확인'),
          const SizedBox(height: 10),
          const _HeroTitle('이 약으로\n문의할까요?'),
          const SizedBox(height: 12),
          Text(
            '약국에는 아래 약품 정보만 전달합니다. 처방전 원본은 저장하거나 전송하지 않아요.',
            style: TextStyle(color: context.palette.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 28),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  for (var index = 0; index < medicineItems.length; index++) ...[
                    Row(
                      children: [
                        const _RoundIcon(icon: LucideIcons.pill),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                medicineItems[index].displayName,
                                style: TextStyle(
                                  color: context.palette.textPrimary,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${medicineItems[index].productCode == null ? '기준정보 확인 필요' : '기준정보에서 선택한 제품'} · ${index + 1}/${medicineItems.length}',
                                style: TextStyle(color: context.palette.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          medicineItems[index].productCode == null
                              ? LucideIcons.circleAlert
                              : LucideIcons.circleCheck,
                          color: medicineItems[index].productCode == null
                              ? context.palette.warning
                              : context.palette.success,
                        ),
                      ],
                    ),
                    if (index != medicineItems.length - 1) const Divider(height: 28),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const _NoticeCard(
            icon: LucideIcons.shieldPlus,
            text: '참고 후보는 약사와 상담할 때만 사용합니다. 바꿔 조제할 수 있는지는 약사가 최종 판단합니다.',
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            key: const Key('confirm-inquiry-medicine-button'),
            onPressed: YakriButtonHaptics.tap(
              medicineItems.every((item) => item.productCode?.trim().isNotEmpty == true)
                  ? onContinue
                  : null,
            ),
            icon: const Icon(LucideIcons.arrowRight),
            label: Text('${medicineItems.length}개 약품으로 문의 계속하기'),
          ),
        ],
      ),
    );
  }
}

class _LocationExplanation extends StatelessWidget {
  const _LocationExplanation({
    this.browseOnly = false,
    required this.onAllow,
    required this.onUseAddress,
    required this.isLoading,
    required this.errorMessage,
    super.key,
  });

  final VoidCallback onAllow;
  final bool browseOnly;
  final VoidCallback onUseAddress;
  final bool isLoading;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return AdaptiveBody(
      child: ListView(
        padding: const EdgeInsets.only(top: 20, bottom: 32),
        children: [
          _Eyebrow(browseOnly ? '위치 설정' : 'STEP 2 · 위치'),
          const SizedBox(height: 10),
          const _HeroTitle('주변 약국을 찾으려면\n위치가 필요해요'),
          const SizedBox(height: 12),
          Text(
            browseOnly
                ? '현재 위치 또는 검색한 장소를 기준으로 주변 약국을 찾아요. 위치는 약국에 전달하거나 문의에 저장하지 않아요.'
                : '현재 위치는 참여 약국 수와 거리를 계산할 때만 사용하며 문의에 저장하지 않아요.',
            style: TextStyle(color: context.palette.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 30),
          const _LocationPrivacyDiagram(),
          const SizedBox(height: 20),
          const _NoticeCard(
            icon: LucideIcons.shield,
            text: '앱을 쓰는 동안에만 확인하고 거리 계산 뒤 바로 지웁니다. 약국에는 내 위치가 전달되지 않습니다.',
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: 12),
            _NoticeCard(
              icon: LucideIcons.mapPinOff,
              text: errorMessage!,
              warning: true,
            ),
          ],
          const SizedBox(height: 28),
          FilledButton.icon(
            key: const Key('allow-inquiry-location-button'),
            onPressed: YakriButtonHaptics.tap(isLoading ? null : onAllow),
            icon: isLoading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(LucideIcons.locateFixed),
            label: Text(isLoading ? '위치 확인 중…' : '위치 사용 허용'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('use-inquiry-address-button'),
            onPressed: YakriButtonHaptics.tap(isLoading ? null : onUseAddress),
            icon: const Icon(LucideIcons.mapPinPen),
            label: const Text('주소로 직접 설정'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          ),
        ],
      ),
    );
  }
}

class _RadiusSelection extends StatefulWidget {
  const _RadiusSelection({
    this.browseOnly = false,
    this.demoMode = false,
    this.selectedPharmacyId,
    required this.onPharmacySelected,
    required this.selectedRadius,
    required this.participantCounts,
    required this.isSubmitting,
    required this.onSelected,
    required this.onSubmit,
    required this.directory,
    required this.onReloadDirectory,
    required this.onChangeLocation,
    super.key,
  });

  final int selectedRadius;
  final bool browseOnly;
  final bool demoMode;
  final String? selectedPharmacyId;
  final ValueChanged<InquiryPharmacy?> onPharmacySelected;
  final Map<int, int> participantCounts;
  final bool isSubmitting;
  final ValueChanged<int> onSelected;
  final VoidCallback onSubmit;
  final PharmacyDirectoryViewModel? directory;
  final VoidCallback onReloadDirectory;
  final VoidCallback onChangeLocation;

  @override
  State<_RadiusSelection> createState() => _RadiusSelectionState();
}

class _RadiusSelectionState extends State<_RadiusSelection> {
  final _scrollController = ScrollController();
  final _submitTargetKey = GlobalKey();
  int _scrollRequest = 0;
  bool _mapInteracting = false;
  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _selectPharmacy(InquiryPharmacy? pharmacy) {
    final request = ++_scrollRequest;
    widget.onPharmacySelected(pharmacy);
    if (pharmacy == null || widget.browseOnly || !widget.demoMode) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients || request != _scrollRequest) return;
      final button = _submitTargetKey.currentContext?.findRenderObject();
      if (button == null || !button.attached) return;
      final position = _scrollController.position;
      final target = RenderAbstractViewport.of(button)
          .getOffsetToReveal(button, 1)
          .offset
          .clamp(position.minScrollExtent, position.maxScrollExtent);
      // Reveal only what is hidden; never aim at an estimated list end.
      if (target <= position.pixels + .5) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scrollController.jumpTo(target);
      } else {
        _scrollController.animateTo(target, duration: YakriMotion.slow, curve: Curves.easeOutCubic);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final browseOnly = widget.browseOnly;
    final demoMode = widget.demoMode;
    final selectedPharmacyId = widget.selectedPharmacyId;
    final selectedRadius = widget.selectedRadius;
    final participantCounts = widget.participantCounts;
    final participantCount = participantCounts[selectedRadius] ?? 0;
    final isSubmitting = widget.isSubmitting;
    final onSelected = widget.onSelected;
    final onSubmit = widget.onSubmit;
    final directory = widget.directory;
    final onReloadDirectory = widget.onReloadDirectory;
    final onChangeLocation = widget.onChangeLocation;
    return AdaptiveBody(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          key: const Key('pharmacy-range-scroll'),
          physics: _mapInteracting ? const NeverScrollableScrollPhysics() : null,
          controller: _scrollController,
          padding: const EdgeInsets.only(top: 20, bottom: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Eyebrow(browseOnly ? '주변 약국' : 'STEP 3 · 주변 약국'),
              const SizedBox(height: 10),
              const _HeroTitle('주변 약국을\n확인해 보세요'),
              const SizedBox(height: 26),
              Semantics(
                liveRegion: true,
                label: directory == null
                    ? (browseOnly
                          ? '약국 위치 서비스 연결 필요'
                          : '반경 ${selectedRadius ~/ 1000}킬로미터, 참여 약국 $participantCount곳')
                    : '반경 ${selectedRadius ~/ 1000}킬로미터, 주변 약국 ${directory.counts[selectedRadius] ?? '확인 중'}',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                  decoration: BoxDecoration(
                    color: context.palette.band,
                    borderRadius: BorderRadius.circular(YakriRadius.lg),
                  ),
                  child: Row(
                    children: [
                      const _RoundIcon(
                        icon: LucideIcons.cross,
                        backgroundColor: YakriColors.mint,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              directory == null
                                  ? (browseOnly ? '약국 위치 연결이 필요해요' : '문의 가능 약국 $participantCount곳')
                                  : directory.counts[selectedRadius] == null
                                  ? '주변 약국 위치 확인 중'
                                  : '주변 약국 ${directory.counts[selectedRadius]! >= 50 ? '50곳 이상' : '${directory.counts[selectedRadius]}곳'}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              directory == null
                                  ? (browseOnly ? '서버 연결 후 다시 확인해 주세요' : 'YakRi에서 문의를 받을 수 있는 약국')
                                  : '공공데이터 위치 · 방문 전 전화 확인',
                              style: TextStyle(color: context.palette.onBandMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, radiusConstraints) {
                  final wide = radiusConstraints.maxWidth >= 300;
                  final choices = [1000, 2000, 3000]
                      .map(
                        (radius) => _RadiusChoice(
                          radius: radius,
                          count: directory == null
                              ? (browseOnly ? null : participantCounts[radius] ?? 0)
                              : directory.counts[radius],
                          isDirectory: browseOnly || directory != null,
                          selected: selectedRadius == radius,
                          onTap: () => onSelected(radius),
                        ),
                      )
                      .toList();
                  return wide
                      ? Row(
                          children: [
                            for (var index = 0; index < choices.length; index++) ...[
                              Expanded(child: choices[index]),
                              if (index != choices.length - 1) const SizedBox(width: 10),
                            ],
                          ],
                        )
                      : Column(
                          children: [
                            for (var index = 0; index < choices.length; index++) ...[
                              choices[index],
                              if (index != choices.length - 1) const SizedBox(height: 10),
                            ],
                          ],
                        );
                },
              ),
              const SizedBox(height: 18),
              if (directory case final directory?) ...[
                if (directory.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (directory.errorMessage != null) ...[
                  Text(directory.errorMessage!),
                  TextButton(
                    onPressed: YakriButtonHaptics.tap(onReloadDirectory),
                    child: const Text('약국 위치 다시 확인'),
                  ),
                ] else if (!directory.isLoading) ...[
                  Text(
                    '주변 약국 위치 ${directory.pharmacies.length}곳 · 최대 50곳',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  PharmacyResponseMap.directory(
                    pharmacies: directory.pharmacies,
                    onInteractionChanged: (active) {
                      if (mounted && _mapInteracting != active) {
                        setState(() => _mapInteracting = active);
                      }
                    },
                    selectedPharmacyId: selectedPharmacyId,
                    onSelectionChanged: _selectPharmacy,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '위치 출처: 건강보험심사평가원 약국 기본 현황. 자료 갱신 지연·누락이 있을 수 있으며 영업 중 또는 YakRi 참여를 뜻하지 않아요.',
                    style: TextStyle(color: context.palette.textSecondary),
                  ),
                ],
                const SizedBox(height: 18),
              ],
              TextButton.icon(
                onPressed: YakriButtonHaptics.tap(onChangeLocation),
                icon: const Icon(LucideIcons.mapPin),
                label: const Text('위치 다시 설정'),
              ),
              const SizedBox(height: 18),
              if (!browseOnly) ...[
                _NoticeCard(
                  icon: participantCount == 0 ? LucideIcons.searchX : LucideIcons.megaphone,
                  text: demoMode
                      ? '문의 대상 약국 $participantCount곳 · 지도에서 문의할 약국을 선택해 주세요.'
                      : participantCount == 0
                      ? '이 반경의 앱 문의 가입 약국: 0곳'
                      : '범위 안의 참여 약국 모두에게 같은 내용을 동시에 보냅니다.',
                  detail: participantCount == 0 ? '지도에 표시된 약국에는\n전화로 문의해 주세요.' : null,
                  warning: participantCount == 0,
                ),
                const SizedBox(height: 28),
                Padding(
                  key: _submitTargetKey,
                  padding: const EdgeInsets.only(bottom: 16),
                  child: FilledButton.icon(
                    key: const Key('send-inquiry-button'),
                    onPressed: YakriButtonHaptics.tap(
                      isSubmitting ||
                              participantCount == 0 ||
                              (demoMode &&
                                  (selectedPharmacyId == null ||
                                      directory == null ||
                                      directory.isLoading ||
                                      directory.pharmacies.isEmpty))
                          ? null
                          : onSubmit,
                    ),
                    icon: isSubmitting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(LucideIcons.send),
                    label: Text(
                      participantCount == 0
                          ? '문의할 수 있는 약국이 없어요'
                          : demoMode
                          ? '선택한 약국에 문의하기'
                          : '$participantCount곳에 한 번에 문의하기',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RadiusChoice extends StatelessWidget {
  const _RadiusChoice({
    required this.radius,
    required this.count,
    this.isDirectory = false,
    required this.selected,
    required this.onTap,
  });

  final int radius;
  final int? count;
  final bool isDirectory;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final kilometers = radius ~/ 1000;
    return Semantics(
      selected: selected,
      button: true,
      label:
          '$kilometers킬로미터, ${isDirectory ? '주변 약국' : '문의 가능 약국'} ${count == null ? '확인 중' : '$count곳'}',
      child: InkWell(
        enableFeedback: false,
        key: Key('inquiry-radius-$radius'),
        onTap: YakriButtonHaptics.tap(onTap),
        borderRadius: BorderRadius.circular(YakriRadius.md),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: selected ? context.palette.mintSoft : context.palette.surface,
            borderRadius: BorderRadius.circular(YakriRadius.md),
            border: Border.all(
              color: selected ? context.palette.accent : context.palette.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                runSpacing: 4,
                children: [
                  Text(
                    '$kilometers km',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  if (selected) ...[
                    Icon(LucideIcons.circleCheck, size: 16, color: context.palette.success),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                count == null
                    ? '확인 중'
                    : '${isDirectory ? '주변' : '문의'} ${count! >= 50 ? '50+' : count}곳',
                style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LocationPrivacyDiagram extends StatelessWidget {
  const _LocationPrivacyDiagram();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: context.palette.navySoft,
        borderRadius: BorderRadius.circular(YakriRadius.xl),
      ),
      child: Row(
        children: [
          Expanded(
            child: _DiagramPoint(icon: LucideIcons.locateFixed, label: '현재 위치'),
          ),
          Icon(LucideIcons.arrowRight, color: context.palette.textSecondary),
          Expanded(
            child: _DiagramPoint(icon: LucideIcons.ruler, label: '거리 계산'),
          ),
          Icon(LucideIcons.x, color: context.palette.danger),
          Expanded(
            child: _DiagramPoint(icon: LucideIcons.trash2, label: '즉시 삭제'),
          ),
        ],
      ),
    );
  }
}

class _DiagramPoint extends StatelessWidget {
  const _DiagramPoint({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: context.palette.textPrimary),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: context.palette.accent,
      fontSize: 12,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.1,
    ),
  );
}

class _HeroTitle extends StatelessWidget {
  const _HeroTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: context.palette.textPrimary,
      fontSize: 30,
      height: 1.2,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _RoundIcon extends StatelessWidget {
  // 기본값이 테마에 따라 달라지므로 생성자에서 정하지 않고 build에서 채운다.
  const _RoundIcon({required this.icon, this.backgroundColor});

  final IconData icon;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) => Container(
    width: 46,
    height: 46,
    decoration: BoxDecoration(
      color: backgroundColor ?? context.palette.navySoft,
      shape: BoxShape.circle,
    ),
    child: Icon(
      icon,
      color: backgroundColor == null ? context.palette.accent : YakriColors.inkNavy,
    ),
  );
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.icon, required this.text, this.detail, this.warning = false});

  final IconData icon;
  final String text;
  final String? detail;
  final bool warning;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: warning ? context.palette.roadIvory : context.palette.surfaceMuted,
      borderRadius: BorderRadius.circular(YakriRadius.md),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: warning ? context.palette.warning : context.palette.textPrimary,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text,
                style: TextStyle(
                  height: 1.5,
                  fontWeight: detail == null ? FontWeight.normal : FontWeight.w600,
                ),
              ),
              if (detail != null) ...[
                const SizedBox(height: 8),
                Text(detail!, style: TextStyle(color: context.palette.textSecondary, height: 1.6)),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

/// Owns the editor until the modal is removed after its reverse transition.
class _InquiryAddressSheet extends StatefulWidget {
  const _InquiryAddressSheet({required this.repository});

  final LocationRepository? repository;
  @override
  State<_InquiryAddressSheet> createState() => _InquiryAddressSheetState();
}

class _InquiryAddressSheetState extends State<_InquiryAddressSheet> {
  final _controller = TextEditingController();
  List<LocationSearchResult> _results = const [];
  bool _searching = false;
  bool _searched = false;
  String? _error;
  int _generation = 0;

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.length < 2) {
      setState(() => _error = '두 글자 이상 입력해 주세요.');
      return;
    }
    final generation = ++_generation;
    setState(() {
      _searching = true;
      _searched = false;
      _error = null;
      _results = const [];
    });
    try {
      final results =
          await widget.repository?.searchPlaces(query) ?? const <LocationSearchResult>[];
      if (!mounted || generation != _generation) return;
      setState(() {
        _results = results;
        _searched = true;
      });
    } on LocationRepositoryException catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted && generation == _generation) setState(() => _searching = false);
    }
  }

  @override
  void dispose() {
    _generation++;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        4,
        24,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '주소로 범위 확인하기',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '검색어는 카카오 장소 검색에 전달돼요. 선택한 위치는 거리 계산에만 쓰고 문의에는 저장하지 않아요.',
            style: TextStyle(color: context.palette.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 20),
          TextField(
            key: const Key('inquiry-address-field'),
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              labelText: '동·도로명·역·건물 이름',
              hintText: '예: 은행동, 역삼역, 아파트 이름',
              prefixIcon: Icon(LucideIcons.mapPin),
            ),
            onChanged: (_) {
              _generation++;
              setState(() {
                _results = const [];
                _searched = false;
                _error = null;
                _searching = false;
              });
            },
            onSubmitted: (_) => _search(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('confirm-inquiry-address-button'),
            onPressed: _searching ? null : YakriButtonHaptics.tap(_search),
            child: Text(_searching ? '검색 중…' : '장소 찾기'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          if (_searched && _results.isEmpty) ...[
            const SizedBox(height: 12),
            const Text('검색 결과가 없어요. 시·구 이름을 함께 입력해 보세요.'),
          ],
          if (_results.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('지역과 주소를 확인한 뒤 선택해 주세요.'),
            SizedBox(
              height: 250,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _results.length,
                itemBuilder: (context, index) {
                  final result = _results[index];
                  return ListTile(
                    key: Key('location-result-$index'),
                    title: Text(result.name),
                    subtitle: Text('${result.address} · ${result.category}'),
                    onTap: YakriButtonHaptics.tap(() => Navigator.of(context).pop(result)),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
