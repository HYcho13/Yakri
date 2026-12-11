import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';

import 'dart:async';

import 'package:yakri_patient/ui/features/search/widgets/inquiry_confirmation_sheet.dart';
import 'package:yakri_patient/data/repositories/saved_pharmacy_repository.dart';
import 'package:yakri_patient/ui/core/widgets/saved_pharmacy_scope.dart';
import 'package:flutter/rendering.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/ui/features/search/views/demo_inquiry_screen.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/features/search/view_models/pharmacy_directory_view_model.dart';
import 'package:yakri_patient/ui/features/search/widgets/pharmacy_response_map.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/preview_repositories.dart';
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

enum InquirySetupStage { medicine, radius }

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
    this.directoryRepository,
  }) : browseOnly = false;

  const InquirySetupScreen.browse({
    required this.repository,
    required this.authRepository,
    required this.agreementRepository,
    this.inquiryRepository,
    this.locationRepository,
    this.directoryRepository,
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

  /// 문의 저장소가 약국 목록을 주지 못할 때 쓰는 목록(둘러보기 모드의 예시 약국).
  final PharmacyDirectoryRepository? directoryRepository;

  @override
  State<InquirySetupScreen> createState() => _InquirySetupScreenState();
}

class _InquirySetupScreenState extends State<InquirySetupScreen> {
  InquirySetupStage _stage = InquirySetupStage.medicine;
  int _radiusMeters = 1000;
  bool _isSubmitting = false, _reviewingInquiry = false, _sendDelayed = false;
  Timer? _sendStatusTimer;
  bool _isLocating = false;
  bool _checkingPermission = false;
  EphemeralLocation? _location;
  String? _selectedPharmacyId;
  String? _locationError, _inquiryError;
  late Map<int, int> _participantCounts;
  PharmacyDirectoryViewModel? _directory;

  List<InquiryMedicineItem> get _medicineItems =>
      widget.medicineItems ?? [InquiryMedicineItem(displayName: widget.medicineName)];

  int get _participantCount => _participantCounts[_radiusMeters] ?? 0;
  bool get _verifiedProducts =>
      _medicineItems.isNotEmpty &&
      _medicineItems.every((item) => item.productCode?.trim().isNotEmpty == true);
  bool get _locationReady =>
      _location != null ||
      (widget.locationRepository == null && widget.inquiryRepository == null && !widget.browseOnly);

  @override
  void initState() {
    super.initState();
    if (widget.browseOnly || _verifiedProducts) {
      _stage = InquirySetupStage.radius;
      _checkingPermission = widget.locationRepository is LocationPermissionReader;
      WidgetsBinding.instance.addPostFrameCallback((_) => _continueToLocation());
    }
    _participantCounts = Map.of(widget.participantCounts);
    final repository = widget.inquiryRepository;
    final directory = repository is PharmacyDirectoryRepository
        ? repository as PharmacyDirectoryRepository
        : widget.directoryRepository;
    if (directory != null) {
      _directory = PharmacyDirectoryViewModel(directory)..addListener(_refreshDirectory);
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
    _sendStatusTimer?.cancel();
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
    if (!mounted) return;
    _goTo(InquirySetupStage.radius);
    final repository = widget.locationRepository;
    if (repository is LocationPermissionReader) {
      setState(() => _checkingPermission = true);
      try {
        final allowed = await (repository as LocationPermissionReader).hasLocationPermission();
        if (!mounted) return;
        if (!allowed &&
            repository is LocationPermissionPromptReader &&
            !await (repository as LocationPermissionPromptReader).needsLocationPermissionPrompt()) {
          if (mounted) setState(() => _locationError = '위치 권한·서비스를 확인하거나 주소로 설정해 주세요.');
          return;
        }
      } catch (_) {
        if (mounted) setState(() => _locationError = '위치 권한을 확인하지 못했어요. 다시 시도하거나 주소로 설정해 주세요.');
        return;
      } finally {
        if (mounted) setState(() => _checkingPermission = false);
      }
    }
    // The map page and its purpose notice are already mounted before OS consent.
    if (mounted) await _useCurrentLocation();
  }

  Future<void> _changeLocation() async {
    if (_isLocating || _isSubmitting) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.l10n.setupLocationTitle, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(context.l10n.setupLocationNotice),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop('current'),
              icon: const Icon(Icons.my_location),
              label: Text(context.l10n.setupUseCurrent),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pop('address'),
              icon: const Icon(Icons.search),
              label: Text(context.l10n.setupUseAddress),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'current') {
      await _useCurrentLocation();
    } else {
      await _useAddress();
    }
  }

  Future<void> _useCurrentLocation() async {
    if (_isLocating) return;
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
      await _applyLocation(location);
    } on LocationRepositoryException catch (error) {
      if (!mounted) return;
      setState(() {
        _locationError = error.message;
        _stage = InquirySetupStage.radius;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _stage = InquirySetupStage.radius;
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
    } catch (_) {
      if (mounted) setState(() => _locationError = '위치를 설정하지 못했어요. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _applyLocation(EphemeralLocation location) async {
    if (!mounted) return;
    final repository = widget.inquiryRepository;
    if (repository == null || widget.browseOnly) {
      setState(() {
        _selectedPharmacyId = null;
        _location = location;
        _stage = InquirySetupStage.radius;
      });
      _directory?.loadAll(location, _radiusMeters);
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
        _selectedPharmacyId = null;
        _location = location;
        _participantCounts = {
          for (var index = 0; index < counts.length; index++)
            const [1000, 2000, 3000][index]: counts[index],
        };
        _stage = InquirySetupStage.radius;
      });
      _directory?.loadAll(location, _radiusMeters);
    } on InquiryRepositoryException catch (error) {
      if (!mounted) return;
      setState(() {
        _locationError = error.message;
        _stage = InquirySetupStage.radius;
      });
    }
  }

  Future<void> _sendInquiry() async {
    if (widget.browseOnly ||
        _isSubmitting ||
        _participantCount == 0 ||
        !_verifiedProducts ||
        (widget.inquiryRepository != null && _location == null)) {
      return;
    }
    setState(() {
      _isSubmitting = true;
      _inquiryError = null;
      _sendDelayed = false;
    });
    try {
      final canContinue = await ensureInquiryAccess(
        context: context,
        authRepository: widget.authRepository,
        agreementRepository: widget.agreementRepository,
      );
      if (!mounted || !canContinue) return;
      final inquiryRepository = widget.inquiryRepository;
      final location = _location;
      if (inquiryRepository is DemoInquiryRepository && location != null) {
        final pharmacies = _directory?.pharmacies ?? [];
        final pharmacy = pharmacies.where((p) => p.id == _selectedPharmacyId).firstOrNull;
        if (pharmacy == null) {
          _reloadDirectory();
          return;
        }
        setState(() => _reviewingInquiry = true);
        final reviewedItems = List<InquiryMedicineItem>.unmodifiable(_medicineItems);
        final reviewedRadius = _radiusMeters;
        final confirmed = await showInquiryConfirmationSheet(
          context: context,
          medicineItems: reviewedItems,
          pharmacy: pharmacy,
        );
        if (mounted) setState(() => _reviewingInquiry = false);
        if (!mounted || !confirmed) return;
        final draft = InquiryDraft(
          medicineItems: reviewedItems,
          radiusMeters: reviewedRadius,
          location: location,
        );
        _sendStatusTimer?.cancel();
        _sendStatusTimer = Timer(const Duration(seconds: 12), () {
          if (mounted && _isSubmitting) setState(() => _sendDelayed = true);
        });
        final record = await (inquiryRepository as DemoInquiryRepository).sendDemo(
          draft,
          pharmacy.id,
        );
        _sendStatusTimer?.cancel();
        if (!mounted) return;
        setState(() {
          _isSubmitting = false;
          _sendDelayed = false;
          _inquiryError = null;
        });
        await Navigator.of(context).push(
          YakriRoute<void>(
            builder: (_) => DemoInquiryScreen(
              repository: inquiryRepository as DemoInquiryRepository,
              draft: draft,
              pharmacies: pharmacies,
              initialPharmacyId: pharmacy.id,
              initialRecord: record,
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
    } on InquiryRepositoryException catch (error) {
      if (mounted) setState(() => _inquiryError = error.message);
    } catch (_) {
      if (mounted) setState(() => _inquiryError = '문의 연결을 확인하지 못했어요. 다시 시도해 주세요.');
    } finally {
      _sendStatusTimer?.cancel();
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _reviewingInquiry = false;
          _sendDelayed = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSubmitting,
      child: Scaffold(
        appBar: YakriAppBar(
          context: context,
          title: Text(_stage == InquirySetupStage.medicine ? '약품 확인 필요' : '주변 약국 찾기'),
        ),
        body: SafeArea(
          child: _stage == InquirySetupStage.medicine
              ? _MedicineConfirmation(
                  key: const ValueKey('inquiry-medicine-stage'),
                  medicineItems: _medicineItems,
                  onContinue: _continueToLocation,
                )
              : _RadiusSelection(
                  key: const ValueKey('inquiry-radius-stage'),
                  demoMode: widget.inquiryRepository is DemoInquiryRepository,
                  browseOnly: widget.browseOnly,
                  selectedPharmacyId: _selectedPharmacyId,
                  onPharmacySelected: (pharmacy) => setState(() {
                    _selectedPharmacyId = pharmacy?.id;
                    _inquiryError = null;
                  }),
                  selectedRadius: _radiusMeters,
                  participantCounts: _participantCounts,
                  isSubmitting: _isSubmitting,
                  reviewingInquiry: _reviewingInquiry,
                  sendDelayed: _sendDelayed,
                  directory: _directory,
                  onReloadDirectory: _reloadDirectory,
                  onChangeLocation: _changeLocation,
                  hasLocation: _locationReady,
                  locating: _isLocating || _checkingPermission,
                  locationError: _locationError,
                  inquiryError: _inquiryError,
                  onUseCurrentLocation: _useCurrentLocation,
                  onUseAddress: _useAddress,
                  medicineItems: widget.browseOnly ? const [] : _medicineItems,
                  onSelected: (radius) {
                    setState(() {
                      _radiusMeters = radius;
                      _selectedPharmacyId = null;
                    });
                    _reloadDirectory();
                  },
                  onSubmit: _sendInquiry,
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

class _RadiusSelection extends StatefulWidget {
  const _RadiusSelection({
    this.browseOnly = false,
    this.demoMode = false,
    this.selectedPharmacyId,
    required this.onPharmacySelected,
    required this.selectedRadius,
    required this.participantCounts,
    required this.isSubmitting,
    required this.reviewingInquiry,
    required this.sendDelayed,
    required this.onSelected,
    required this.onSubmit,
    required this.directory,
    required this.onReloadDirectory,
    required this.onChangeLocation,
    required this.hasLocation,
    required this.locating,
    required this.onUseCurrentLocation,
    required this.onUseAddress,
    required this.medicineItems,
    this.locationError,
    this.inquiryError,
    super.key,
  });

  final int selectedRadius;
  final bool browseOnly;
  final bool demoMode;
  final String? selectedPharmacyId;
  final ValueChanged<InquiryPharmacy?> onPharmacySelected;
  final Map<int, int> participantCounts;
  final bool isSubmitting, reviewingInquiry, sendDelayed;
  final ValueChanged<int> onSelected;
  final VoidCallback onSubmit;
  final PharmacyDirectoryViewModel? directory;
  final VoidCallback onReloadDirectory;
  final VoidCallback onChangeLocation;
  final bool hasLocation, locating;
  final String? locationError, inquiryError;
  final VoidCallback onUseCurrentLocation, onUseAddress;
  final List<InquiryMedicineItem> medicineItems;

  @override
  State<_RadiusSelection> createState() => _RadiusSelectionState();
}

class _RadiusSelectionState extends State<_RadiusSelection> {
  final _scrollController = ScrollController();
  final _submitTargetKey = GlobalKey();
  int _scrollRequest = 0;
  bool _mapInteracting = false, _savingPharmacy = false, _savedSelectionAttempted = false;
  SavedPharmacyRepository? _savedRepository;
  SavedPharmacy? _savedPharmacy;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = SavedPharmacyScope.maybeOf(context);
    if (repository != _savedRepository) {
      _savedRepository = repository;
      _restoreSavedPharmacy();
    }
  }

  @override
  void didUpdateWidget(covariant _RadiusSelection oldWidget) {
    super.didUpdateWidget(oldWidget);
    _applySavedSelection();
  }

  Future<void> _restoreSavedPharmacy() async {
    try {
      final saved = await _savedRepository?.load();
      if (!mounted) return;
      setState(() => _savedPharmacy = saved);
      _applySavedSelection();
    } catch (_) {
      // Optional device preference never blocks public pharmacy browsing.
    }
  }

  void _applySavedSelection() {
    final saved = _savedPharmacy;
    if (!widget.hasLocation ||
        _savedSelectionAttempted ||
        saved == null ||
        widget.selectedPharmacyId != null) {
      return;
    }
    final match = widget.directory?.pharmacies.where((p) => p.id == saved.id).firstOrNull;
    if (match == null) return;
    _savedSelectionAttempted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.selectedPharmacyId == null) widget.onPharmacySelected(match);
    });
  }

  Future<void> _savePharmacy(InquiryPharmacy pharmacy) async {
    if (_savingPharmacy || _savedRepository == null) return;
    setState(() => _savingPharmacy = true);
    try {
      final saved = SavedPharmacy(id: pharmacy.id, name: pharmacy.displayName);
      await _savedRepository!.save(saved);
      if (mounted) setState(() => _savedPharmacy = saved);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('선택 약국을 이 계정의 기기에 저장했어요. 문의 가능 여부는 다시 확인해요.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error is FormatException ? error.message : '약국을 저장하지 못했어요. 다시 시도해 주세요.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _savingPharmacy = false);
    }
  }

  Future<void> _clearSavedPharmacy() async {
    if (_savingPharmacy || _savedRepository == null) return;
    setState(() => _savingPharmacy = true);
    try {
      await _savedRepository!.clear();
      if (mounted) {
        setState(() => _savedPharmacy = null);
        widget.onPharmacySelected(null);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('단골 약국을 해제하지 못했어요. 다시 시도해 주세요.')));
      }
    } finally {
      if (mounted) setState(() => _savingPharmacy = false);
    }
  }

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

  Future<void> _chooseFromList() async {
    final pharmacies = widget.directory?.pharmacies ?? [];
    if (widget.isSubmitting || pharmacies.isEmpty) return;
    final chosen = await showModalBottomSheet<InquiryPharmacy>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .65,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Text(
                context.l10n.setupChooseList,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Expanded(
              child: ListView.separated(
                itemCount: pharmacies.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final pharmacy = pharmacies[index];
                  return ListTile(
                    key: ValueKey('pharmacy-list-${pharmacy.id}'),
                    leading: Icon(
                      pharmacy.id == widget.selectedPharmacyId
                          ? Icons.check_circle
                          : Icons.local_pharmacy_outlined,
                    ),
                    title: Text(pharmacy.displayName),
                    subtitle: Text('${pharmacy.address} · 약 ${pharmacy.distanceMeters}m'),
                    onTap: YakriButtonHaptics.tap(() => Navigator.of(context).pop(pharmacy)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted && chosen != null) _selectPharmacy(chosen);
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
              _Eyebrow(browseOnly ? context.l10n.setupNearby : context.l10n.setupSelectNearby),
              const SizedBox(height: 10),
              _HeroTitle(context.l10n.setupNearbyTitle),
              if (widget.medicineItems.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  '문의 약품 ${widget.medicineItems.length}개 · 기준정보에서 선택한 제품',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
              const SizedBox(height: 12),
              Text(
                '위치는 거리 계산에만 사용하며 약국·문의에 저장하지 않아요.',
                style: TextStyle(color: context.palette.textSecondary),
              ),
              if (!widget.hasLocation || widget.locating || widget.locationError != null) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          widget.locating
                              ? context.l10n.setupLocating
                              : context.l10n.setupSetLocation,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (widget.locationError != null) ...[
                          const SizedBox(height: 8),
                          Text(widget.locationError!),
                        ],
                        if (widget.locating) ...[
                          const SizedBox(height: 12),
                          const LinearProgressIndicator(),
                        ],
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          key: const Key('allow-inquiry-location-button'),
                          onPressed: widget.locating || isSubmitting
                              ? null
                              : widget.onUseCurrentLocation,
                          icon: const Icon(Icons.my_location),
                          label: Text(context.l10n.setupUseCurrent),
                        ),
                        OutlinedButton.icon(
                          key: const Key('use-inquiry-address-button'),
                          onPressed: widget.locating || isSubmitting ? null : widget.onUseAddress,
                          icon: const Icon(Icons.search),
                          label: Text(context.l10n.setupUseAddress),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 26),
              if (widget.hasLocation && !widget.locating)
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
                          backgroundColor: YakriColors.blue,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                directory == null
                                    ? (browseOnly
                                          ? '약국 위치 연결이 필요해요'
                                          : '문의 가능 약국 $participantCount곳')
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
                                    : directory.repository is PreviewPharmacyDirectoryRepository
                                    ? '예시 위치 · 둘러보기용 가상 약국'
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
              Semantics(
                label: '문의 반경',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '반경 ${selectedRadius ~/ 1000} km',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    SizedBox(
                      height: 56,
                      child: Slider(
                        key: const Key('inquiry-radius-slider'),
                        min: 1000,
                        max: 3000,
                        divisions: 2,
                        value: selectedRadius.toDouble(),
                        label: '${selectedRadius ~/ 1000} km',
                        semanticFormatterCallback: (value) => '반경 ${value ~/ 1000}킬로미터',
                        onChanged: isSubmitting
                            ? null
                            : (value) => onSelected((value / 1000).round() * 1000),
                      ),
                    ),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text('1 km')),
                        Expanded(child: Text('2 km', textAlign: TextAlign.center)),
                        Expanded(child: Text('3 km', textAlign: TextAlign.end)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (widget.hasLocation) ...[
                if (widget.locationError != null)
                  Text(widget.locationError!, key: const Key('inquiry-location-error')),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: YakriButtonHaptics.tap(
                      widget.locating || isSubmitting ? null : onChangeLocation,
                    ),
                    icon: const Icon(LucideIcons.mapPin),
                    label: Text(context.l10n.setupChangeLocation),
                  ),
                ),
              ],
              if (widget.hasLocation && directory != null) ...[
                if (directory.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (directory.errorMessage != null) ...[
                  Text(directory.errorMessage!),
                  TextButton(
                    onPressed: YakriButtonHaptics.tap(onReloadDirectory),
                    child: Text(context.l10n.setupRetryPharmacies),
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
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const Key('choose-pharmacy-list'),
                    onPressed: isSubmitting || directory.pharmacies.isEmpty
                        ? null
                        : _chooseFromList,
                    icon: const Icon(Icons.list_alt),
                    label: Text(context.l10n.setupChooseList),
                  ),
                  if (_savedRepository != null) ...[
                    const SizedBox(height: 12),
                    if (directory.pharmacies.where((p) => p.id == selectedPharmacyId).firstOrNull
                        case final selected?)
                      OutlinedButton.icon(
                        key: const Key('save-selected-pharmacy'),
                        onPressed: _savingPharmacy ? null : () => _savePharmacy(selected),
                        icon: const Icon(Icons.bookmark_outline),
                        label: Text(
                          _savedPharmacy?.id == selected.id ? '단골 약국 · 선택 갱신' : '단골 약국으로 저장',
                        ),
                      ),
                    if (_savedPharmacy != null) ...[
                      Text('단골 약국: ${_savedPharmacy!.name} · 계정별 이 기기에만 저장'),
                      TextButton(
                        key: const Key('clear-saved-pharmacy'),
                        onPressed: _savingPharmacy ? null : _clearSavedPharmacy,
                        child: const Text('단골 약국 해제'),
                      ),
                    ],
                  ],
                  const SizedBox(height: 8),
                  Text(
                    directory.repository is PreviewPharmacyDirectoryRepository
                        ? '둘러보기용 예시 약국이에요. 고른 위치 주변에 가상으로 놓은 약국이라 실제 약국·주소와 관계없어요. 로그인하면 실제 약국 위치를 보여줘요.'
                        : '위치 출처: 건강보험심사평가원 약국 기본 현황. 자료 갱신 지연·누락이 있을 수 있으며 영업 중 또는 YakRi 참여를 뜻하지 않아요.',
                    style: TextStyle(color: context.palette.textSecondary),
                  ),
                ],
                const SizedBox(height: 18),
              ],
              const SizedBox(height: 18),
              if (!browseOnly) ...[
                if (widget.sendDelayed) ...[
                  const Text(
                    '접수 응답 확인이 지연되고 있어요. 중복으로 보내지 않고 결과를 기다리고 있어요.',
                    key: Key('inquiry-send-delayed'),
                  ),
                  const SizedBox(height: 12),
                ],
                if (widget.inquiryError != null) ...[
                  Text(widget.inquiryError!, key: const Key('inquiry-send-error')),
                  const SizedBox(height: 12),
                ],
                if (widget.hasLocation && !widget.locating)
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
                              !widget.hasLocation ||
                              widget.locating ||
                              participantCount == 0 ||
                              (demoMode &&
                                  (selectedPharmacyId == null ||
                                      directory == null ||
                                      directory.isLoading ||
                                      directory.pharmacies.isEmpty))
                          ? null
                          : onSubmit,
                    ),
                    icon: isSubmitting && !widget.reviewingInquiry
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(LucideIcons.send),
                    label: Text(
                      widget.reviewingInquiry
                          ? '문의 내용 확인 중'
                          : isSubmitting
                          ? (widget.sendDelayed ? '접수 결과 확인 중…' : '문의를 보내고 있어요…')
                          : !widget.hasLocation
                          ? '위치 설정 후 문의할 수 있어요'
                          : participantCount == 0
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
      color: backgroundColor == null ? context.palette.accent : Colors.white,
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
            '검색어는 장소 검색(카카오 또는 기기 지도)에만 전달돼요. 선택한 위치는 거리 계산에만 쓰고 문의에는 저장하지 않아요.',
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
