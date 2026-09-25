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
  });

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
  EphemeralLocation? _location;
  String? _locationError;
  late Map<int, int> _participantCounts;

  List<InquiryMedicineItem> get _medicineItems =>
      widget.medicineItems ?? [InquiryMedicineItem(displayName: widget.medicineName)];

  int get _participantCount => _participantCounts[_radiusMeters] ?? 0;

  @override
  void initState() {
    super.initState();
    _participantCounts = Map.of(widget.participantCounts);
  }

  void _goTo(InquirySetupStage stage) => setState(() => _stage = stage);

  Future<void> _useCurrentLocation() async {
    final repository = widget.locationRepository;
    if (repository == null) {
      _goTo(InquirySetupStage.radius);
      return;
    }
    setState(() {
      _isLocating = true;
      _locationError = null;
    });
    try {
      await _applyLocation(await repository.currentLocation());
    } on LocationRepositoryException catch (error) {
      if (!mounted) return;
      setState(() => _locationError = error.message);
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _useAddress() async {
    final controller = TextEditingController();
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          4,
          24,
          MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '주소로 범위 확인하기',
              style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '입력한 주소는 거리 계산에만 사용하고 문의에는 저장하지 않아요.',
              style: TextStyle(color: context.palette.textSecondary, height: 1.45),
            ),
            const SizedBox(height: 20),
            TextField(
              key: const Key('inquiry-address-field'),
              controller: controller,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: '도로명 또는 동 이름',
                hintText: '예: 역삼동',
                prefixIcon: Icon(LucideIcons.mapPin),
              ),
              onSubmitted: (value) {
                if (value.trim().isNotEmpty) {
                  Navigator.of(sheetContext).pop(value.trim());
                }
              },
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('confirm-inquiry-address-button'),
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  Navigator.of(sheetContext).pop(controller.text.trim());
                }
              },
              child: const Text('이 주소 사용하기'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (selected == null || !mounted) return;
    final repository = widget.locationRepository;
    if (repository == null) {
      _goTo(InquirySetupStage.radius);
      return;
    }
    setState(() {
      _isLocating = true;
      _locationError = null;
    });
    try {
      await _applyLocation(await repository.locationFromAddress(selected));
    } on LocationRepositoryException catch (error) {
      if (!mounted) return;
      setState(() => _locationError = error.message);
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _applyLocation(EphemeralLocation location) async {
    _location = location;
    final repository = widget.inquiryRepository;
    if (repository == null) {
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
    if (_isSubmitting || _participantCount == 0) return;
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
      canPop: _stage == InquirySetupStage.medicine,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        setState(() {
          _stage = switch (_stage) {
            InquirySetupStage.radius => InquirySetupStage.location,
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
            InquirySetupStage.location => '위치 사용 안내',
            InquirySetupStage.radius => '문의 범위 설정',
          }),
        ),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: switch (_stage) {
              InquirySetupStage.medicine => _MedicineConfirmation(
                key: const ValueKey('inquiry-medicine-stage'),
                medicineItems: _medicineItems,
                onContinue: () => _goTo(InquirySetupStage.location),
              ),
              InquirySetupStage.location => _LocationExplanation(
                key: const ValueKey('inquiry-location-stage'),
                onAllow: _useCurrentLocation,
                onUseAddress: _useAddress,
                isLoading: _isLocating,
                errorMessage: _locationError,
              ),
              InquirySetupStage.radius => _RadiusSelection(
                key: const ValueKey('inquiry-radius-stage'),
                selectedRadius: _radiusMeters,
                participantCounts: _participantCounts,
                isSubmitting: _isSubmitting,
                onSelected: (radius) => setState(() => _radiusMeters = radius),
                onSubmit: _sendInquiry,
              ),
            },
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
                                '제품명 확인 완료 · ${index + 1}/${medicineItems.length}',
                                style: TextStyle(color: context.palette.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          LucideIcons.circleCheck,
                          color: context.palette.success,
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
            onPressed: onContinue,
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
    required this.onAllow,
    required this.onUseAddress,
    required this.isLoading,
    required this.errorMessage,
    super.key,
  });

  final VoidCallback onAllow;
  final VoidCallback onUseAddress;
  final bool isLoading;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return AdaptiveBody(
      child: ListView(
        padding: const EdgeInsets.only(top: 20, bottom: 32),
        children: [
          const _Eyebrow('STEP 2 · 위치'),
          const SizedBox(height: 10),
          const _HeroTitle('주변 약국을 찾으려면\n위치가 필요해요'),
          const SizedBox(height: 12),
          Text(
            '현재 위치는 참여 약국 수와 거리를 계산할 때만 사용하며 문의에 저장하지 않아요.',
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
            onPressed: isLoading ? null : onAllow,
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
            onPressed: isLoading ? null : onUseAddress,
            icon: const Icon(LucideIcons.mapPinPen),
            label: const Text('주소로 직접 설정'),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          ),
        ],
      ),
    );
  }
}

class _RadiusSelection extends StatelessWidget {
  const _RadiusSelection({
    required this.selectedRadius,
    required this.participantCounts,
    required this.isSubmitting,
    required this.onSelected,
    required this.onSubmit,
    super.key,
  });

  final int selectedRadius;
  final Map<int, int> participantCounts;
  final bool isSubmitting;
  final ValueChanged<int> onSelected;
  final VoidCallback onSubmit;

  int get participantCount => participantCounts[selectedRadius] ?? 0;

  @override
  Widget build(BuildContext context) {
    return AdaptiveBody(
      child: LayoutBuilder(
        builder: (context, constraints) => ListView(
          padding: const EdgeInsets.only(top: 20, bottom: 32),
          children: [
            const _Eyebrow('STEP 3 · 문의 범위'),
            const SizedBox(height: 10),
            const _HeroTitle('어느 범위까지\n문의할까요?'),
            const SizedBox(height: 26),
            Semantics(
              liveRegion: true,
              label: '반경 ${selectedRadius ~/ 1000}킬로미터, 참여 약국 $participantCount곳',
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
                            '$participantCount곳의 참여 약국',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '등록 운영시간 기준 영업 중',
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
                final wide = radiusConstraints.maxWidth >= 520;
                final choices = [1000, 2000, 3000]
                    .map(
                      (radius) => _RadiusChoice(
                        radius: radius,
                        count: participantCounts[radius] ?? 0,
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
            _NoticeCard(
              icon: participantCount == 0 ? LucideIcons.searchX : LucideIcons.megaphone,
              text: participantCount == 0
                  ? '이 범위에는 참여 약국이 없어요. 반경을 넓히거나 다른 위치로 다시 확인해 주세요.'
                  : '범위 안의 참여 약국 모두에게 같은 내용을 동시에 보냅니다.',
              warning: participantCount == 0,
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              key: const Key('send-inquiry-button'),
              onPressed: isSubmitting || participantCount == 0 ? null : onSubmit,
              icon: isSubmitting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.send),
              label: Text(
                participantCount == 0 ? '문의할 수 있는 약국이 없어요' : '$participantCount곳에 한 번에 문의하기',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RadiusChoice extends StatelessWidget {
  const _RadiusChoice({
    required this.radius,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final int radius;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final kilometers = radius ~/ 1000;
    return Semantics(
      selected: selected,
      button: true,
      label: '$kilometers킬로미터, 참여 약국 $count곳',
      child: InkWell(
        key: Key('inquiry-radius-$radius'),
        onTap: onTap,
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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$kilometers km',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 8),
              Text(
                '$count곳',
                style: TextStyle(color: context.palette.textSecondary),
              ),
              if (selected) ...[
                const SizedBox(width: 8),
                Icon(LucideIcons.circleCheck, size: 18, color: context.palette.success),
              ],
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
  const _NoticeCard({required this.icon, required this.text, this.warning = false});

  final IconData icon;
  final String text;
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
        Expanded(child: Text(text, style: const TextStyle(height: 1.45))),
      ],
    ),
  );
}
