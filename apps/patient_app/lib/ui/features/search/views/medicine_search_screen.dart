import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/project_pharmacy_repository.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/features/auth/inquiry_access_gate.dart';
import 'package:yakri_patient/ui/features/search/views/demo_inquiry_screen.dart';
import 'package:yakri_patient/ui/features/search/widgets/project_pharmacy_action.dart';
import 'package:yakri_patient/ui/features/search/widgets/medicine_catalog_name.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/widgets/official_medicine_information_link.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/pharmacy_repository.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/ui/core/theme/yakri_motion.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/search/view_models/medicine_catalog_search_view_model.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_setup_screen.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_page_heading.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_glass_surface.dart';

class MedicineSearchScreen extends StatefulWidget {
  const MedicineSearchScreen({
    required this.repository,
    required this.authRepository,
    required this.agreementRepository,
    required this.medicineCatalogRepository,
    super.key,
    this.initialMedicine,
    this.selectionOnly = false,
    this.inquiryRepository,
    this.locationRepository,
  });

  final PharmacyRepository repository;
  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final MedicineCatalogRepository medicineCatalogRepository;
  final String? initialMedicine;
  final bool selectionOnly;
  final InquiryRepository? inquiryRepository;
  final LocationRepository? locationRepository;

  @override
  State<MedicineSearchScreen> createState() => _MedicineSearchScreenState();
}

class _MedicineSearchScreenState extends State<MedicineSearchScreen> {
  MedicineCatalogItem? _selectedMedicine;
  String? _searchQueryBeforeSelection;
  late final TextEditingController _controller;
  late final MedicineCatalogSearchViewModel _catalogViewModel;
  final _inputFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialMedicine);
    _catalogViewModel = MedicineCatalogSearchViewModel(
      widget.medicineCatalogRepository,
    )..addListener(_refresh);
    if (widget.initialMedicine case final initialMedicine?) {
      _catalogViewModel.queryChanged(initialMedicine);
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    _inputFocus.dispose();
    _catalogViewModel.removeListener(_refresh);
    _catalogViewModel.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final medicine = _selectedMedicine;
    if (medicine == null || _controller.text.trim() != medicine.displayName) {
      await _catalogViewModel.retry(_controller.text);
      return;
    }
    FocusScope.of(context).unfocus();

    if (widget.selectionOnly) {
      Navigator.of(context).pop(medicine);
      return;
    }
    Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => InquirySetupScreen(
          medicineName: medicine.displayName,
          medicineItems: [
            InquiryMedicineItem(
              displayName: medicine.displayName,
              productCode: medicine.productCode,
              ingredientCode: medicine.ingredientCode,
              dosageForm: medicine.dosageForm,
              strength: medicine.strength,
            ),
          ],
          repository: widget.repository,
          authRepository: widget.authRepository,
          agreementRepository: widget.agreementRepository,
          inquiryRepository: widget.inquiryRepository,
          locationRepository: widget.locationRepository,
        ),
      ),
    );
  }

  Future<void> _projectInquiry(ProjectPharmacy pharmacy) async {
    final medicine = _selectedMedicine;
    final repository = widget.inquiryRepository;
    if (medicine == null ||
        repository is! ProjectPharmacyRepository ||
        repository is! DemoInquiryRepository) {
      return;
    }
    final allowed = await ensureInquiryAccess(
      context: context,
      authRepository: widget.authRepository,
      agreementRepository: widget.agreementRepository,
    );
    if (!mounted || !allowed) return;
    await Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => DemoInquiryScreen(
          repository: ProjectInquiryAdapter(
            repository as ProjectPharmacyRepository,
            repository as DemoInquiryRepository,
          ),
          projectPharmacy: true,
          draft: InquiryDraft(
            medicineItems: [
              InquiryMedicineItem(
                displayName: medicine.displayName,
                productCode: medicine.productCode,
              ),
            ],
            radiusMeters: 1000,
            location: const EphemeralLocation(latitude: 0, longitude: 0),
          ),
          pharmacies: [
            InquiryPharmacy(
              id: pharmacy.id,
              displayName: pharmacy.name,
              address: '',
              phoneNumber: null,
              distanceMeters: 0,
              latitude: 0,
              longitude: 0,
            ),
          ],
          initialPharmacyId: pharmacy.id,
        ),
      ),
    );
  }

  void _selectMedicine(MedicineCatalogItem medicine) {
    if (medicine.productCode.trim().isEmpty ||
        _catalogViewModel.stage != MedicineCatalogSearchStage.results ||
        !_catalogViewModel.results.any(
          (item) =>
              item.productCode == medicine.productCode && item.displayName == medicine.displayName,
        )) {
      return;
    }
    _searchQueryBeforeSelection = _controller.text;
    setState(() => _selectedMedicine = medicine);
    _controller.value = TextEditingValue(
      text: medicine.displayName,
      selection: TextSelection.collapsed(offset: medicine.displayName.length),
    );
    FocusScope.of(context).unfocus();
  }

  void _editSelection() {
    final query = _searchQueryBeforeSelection ?? _controller.text;
    setState(() => _selectedMedicine = null);
    _controller.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    _catalogViewModel.queryChanged(query);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _selectedMedicine == null) _inputFocus.requestFocus();
    });
  }

  void _clearQuery() {
    _controller.clear();
    setState(() => _selectedMedicine = null);
    _catalogViewModel.queryChanged('');
    _inputFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      appBar: YakriAppBar(context: context, title: const Text('약품명 확인')),
      body: SafeArea(
        bottom: false,
        child: AdaptiveBody(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(top: 20, bottom: 24),
            children: [
              YakriPageHeading(
                title: _selectedMedicine == null ? '약품명을 입력해 주세요' : '선택한 약품을 확인해 주세요',
                description: _selectedMedicine == null
                    ? '공식 의약품 정보에서 확인하고, 주변 약국에 문의할 수 있어요.'
                    : '제품명과 등록명 세부정보를 확인한 뒤 문의해 주세요.',
              ),
              const SizedBox(height: 26),
              if (_selectedMedicine == null) ...[
                TextField(
                  minLines: 1,
                  maxLines: 3,
                  key: const Key('medicine-name-field'),
                  controller: _controller,
                  focusNode: _inputFocus,
                  autofocus: widget.initialMedicine == null,
                  textInputAction: TextInputAction.search,
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  onChanged: (value) {
                    setState(() => _selectedMedicine = null);
                    _catalogViewModel.queryChanged(value);
                  },
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: '약품명',
                    hintText: '예: 타이레놀정 500mg',
                    prefixIcon: const Icon(LucideIcons.pill),
                    border: const OutlineInputBorder(),
                    suffixIcon: _controller.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: '약품명 지우기',
                            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                            onPressed: YakriButtonHaptics.tap(_clearQuery),
                            icon: const Icon(LucideIcons.x),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedSize(
                  duration: YakriMotion.normal,
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: YakriMotion.fast,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.topCenter,
                      children: [...previousChildren, ?currentChild],
                    ),
                    child: _CatalogPanel(
                      key: ValueKey(_catalogViewModel.stage),
                      stage: _catalogViewModel.stage,
                      results: _catalogViewModel.results,
                      message: _catalogViewModel.message,
                      onRetry: () => _catalogViewModel.retry(_controller.text),
                      onSelected: _selectMedicine,
                    ),
                  ),
                ),
              ] else
                Card(
                  key: const Key('selected-medicine-card'),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(LucideIcons.circleCheck, color: context.palette.accent, size: 18),
                            const SizedBox(width: 8),
                            const Expanded(child: Text('기준정보에서 선택한 약품')),
                          ],
                        ),
                        const SizedBox(height: 16),
                        MedicineCatalogName(registeredName: _selectedMedicine!.displayName),
                        const SizedBox(height: 16),
                        const OfficialMedicineInformationLink(),
                        const SizedBox(height: 12),
                        if (_selectedMedicine!.ingredientName case final ingredient?)
                          Text('성분: $ingredient'),
                        if (_selectedMedicine!.strength case final strength?) Text('규격: $strength'),
                        if (_selectedMedicine!.manufacturer case final manufacturer?)
                          Text('제조사: $manufacturer'),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            key: const Key('edit-selected-medicine-button'),
                            onPressed: YakriButtonHaptics.tap(_editSelection),
                            icon: const Icon(LucideIcons.search),
                            label: const Text('약품 다시 검색'),
                          ),
                        ),
                        if (!widget.selectionOnly &&
                            widget.inquiryRepository is ProjectPharmacyRepository)
                          ProjectPharmacyAction(
                            repository: widget.inquiryRepository as ProjectPharmacyRepository,
                            onChoose: (p) => _projectInquiry(p),
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              const _PrivacyCard(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: keyboardVisible
          ? null
          : _InquiryActionBar(
              onPressed: _selectedMedicine == null ? null : _submit,
              label: widget.selectionOnly ? '이 약품으로 확인' : '주변 약국에 문의하기',
            ),
    );
  }
}

/// 핵심 액션을 하단에 고정한다.
///
/// 스크롤 중간에 두면 키보드에 가리거나 한 손 조작 시 엄지가 닿지 않는다
/// (docs/AI_HANDOFF.md "Gemini 결과" 접근성 TOP 5의 4번 참고).
/// 키보드가 표시되는 동안 호출자가 숨겨 검색 결과의 세로 공간을 확보한다.
class _InquiryActionBar extends StatelessWidget {
  const _InquiryActionBar({required this.onPressed, required this.label});

  final VoidCallback? onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: YakriGlassSurface(
          borderRadius: BorderRadius.circular(YakriRadius.xl),
          showShadow: true,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // AdaptiveBody의 Center는 세로로 무한 확장해 본문 높이를 0으로 만든다.
                // 같은 폭 규칙만 쓰고 높이는 자식에 맞춘다(heightFactor: 1).
                final horizontalPadding = constraints.maxWidth >= 700 ? 32.0 : 20.0;
                return Align(
                  alignment: Alignment.topCenter,
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: horizontalPadding / 2),
                      child: FilledButton.icon(
                        key: const Key('start-inquiry-button'),
                        onPressed: YakriButtonHaptics.tap(onPressed),
                        icon: const Icon(LucideIcons.send),
                        label: Text(label),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogPanel extends StatelessWidget {
  const _CatalogPanel({
    required this.stage,
    required this.results,
    required this.onRetry,
    required this.onSelected,
    this.message,
    super.key,
  });

  final MedicineCatalogSearchStage stage;
  final List<MedicineCatalogItem> results;
  final String? message;
  final VoidCallback onRetry;
  final ValueChanged<MedicineCatalogItem> onSelected;

  @override
  Widget build(BuildContext context) {
    return switch (stage) {
      MedicineCatalogSearchStage.idle => const _SearchGuidance(),
      MedicineCatalogSearchStage.loading => const _SearchLoading(),
      MedicineCatalogSearchStage.empty => const _SearchMessage(
        icon: LucideIcons.searchX,
        message: '일치하는 약품 기준정보가 없어요. 제품명을 다시 확인해 주세요. 검색 결과에서 약품을 선택해야 문의할 수 있어요.',
      ),
      MedicineCatalogSearchStage.failed => _SearchMessage(
        icon: LucideIcons.cloudOff,
        message: message!,
        actionLabel: '다시 검색',
        onAction: onRetry,
      ),
      MedicineCatalogSearchStage.results => _CatalogResults(
        results: results,
        onSelected: onSelected,
      ),
    };
  }
}

class _SearchGuidance extends StatelessWidget {
  const _SearchGuidance();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        '두 글자 이상 입력하면 제품명·성분명을 찾아드려요.',
        style: TextStyle(color: context.palette.textSecondary, fontSize: 13),
      ),
    );
  }
}

class _SearchLoading extends StatelessWidget {
  const _SearchLoading();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '약품 기준정보 검색 중',
      child: LinearProgressIndicator(
        minHeight: 3,
        backgroundColor: context.palette.surfaceMuted,
      ),
    );
  }
}

class _SearchMessage extends StatelessWidget {
  const _SearchMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(YakriRadius.md),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: context.palette.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: context.palette.textSecondary,
                height: 1.4,
              ),
            ),
          ),
          if (actionLabel case final label?) ...[
            const SizedBox(width: 8),
            TextButton(onPressed: YakriButtonHaptics.tap(onAction), child: Text(label)),
          ],
        ],
      ),
    );
  }
}

class _CatalogResults extends StatelessWidget {
  const _CatalogResults({required this.results, required this.onSelected});

  final List<MedicineCatalogItem> results;
  final ValueChanged<MedicineCatalogItem> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(YakriRadius.md),
        border: Border.all(color: context.palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < results.length; index++) ...[
            _CatalogResultTile(
              medicine: results[index],
              onTap: () => onSelected(results[index]),
            ),
            if (index != results.length - 1) Divider(height: 1, color: context.palette.border),
          ],
          Padding(
            padding: EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Text(
              '공공 기준정보이며 재고·조제 가능 여부를 뜻하지 않아요.',
              style: TextStyle(
                color: context.palette.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CatalogResultTile extends StatelessWidget {
  const _CatalogResultTile({required this.medicine, required this.onTap});

  final MedicineCatalogItem medicine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${medicine.displayName}, 선택',
      child: InkWell(
        enableFeedback: false,
        key: Key('medicine-catalog-${medicine.productCode}'),
        onTap: YakriButtonHaptics.tap(onTap),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: context.palette.mintSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.pill,
                  size: 20,
                  color: context.palette.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MedicineCatalogName(registeredName: medicine.displayName),

                    if (medicine.supportingLabel.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        medicine.supportingLabel,

                        style: TextStyle(
                          color: context.palette.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                LucideIcons.arrowUpLeft,
                size: 18,
                color: context.palette.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Icon(LucideIcons.lock, size: 21),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                '약국에는 약품명과 대략적인 문의 반경만 전달돼요. 정확한 위치와 처방전 원본은 보내지 않아요.',
                style: TextStyle(height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
