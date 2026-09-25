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
    this.inquiryRepository,
    this.locationRepository,
  });

  final PharmacyRepository repository;
  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final MedicineCatalogRepository medicineCatalogRepository;
  final String? initialMedicine;
  final InquiryRepository? inquiryRepository;
  final LocationRepository? locationRepository;

  @override
  State<MedicineSearchScreen> createState() => _MedicineSearchScreenState();
}

class _MedicineSearchScreenState extends State<MedicineSearchScreen> {
  late final TextEditingController _controller;
  late final MedicineCatalogSearchViewModel _catalogViewModel;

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
    _catalogViewModel.removeListener(_refresh);
    _catalogViewModel.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final medicine = _controller.text.trim();
    if (medicine.isEmpty) return;
    FocusScope.of(context).unfocus();

    Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => InquirySetupScreen(
          medicineName: medicine,
          repository: widget.repository,
          authRepository: widget.authRepository,
          agreementRepository: widget.agreementRepository,
          inquiryRepository: widget.inquiryRepository,
          locationRepository: widget.locationRepository,
        ),
      ),
    );
  }

  void _selectMedicine(MedicineCatalogItem medicine) {
    _controller.value = TextEditingValue(
      text: medicine.displayName,
      selection: TextSelection.collapsed(offset: medicine.displayName.length),
    );
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: YakriAppBar(context: context, title: const Text('약품명 확인')),
      body: SafeArea(
        bottom: false,
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.only(top: 20, bottom: 24),
            children: [
              const YakriPageHeading(
                title: '약품명을 입력해 주세요',
                description: '공식 의약품 정보에서 확인하고, 주변 약국에 문의할 수 있어요.',
              ),
              const SizedBox(height: 26),
              TextField(
                key: const Key('medicine-name-field'),
                controller: _controller,
                autofocus: widget.initialMedicine == null,
                textInputAction: TextInputAction.search,
                onChanged: _catalogViewModel.queryChanged,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: '약품명',
                  hintText: '예: 타이레놀정 500mg',
                  prefixIcon: Icon(LucideIcons.pill),
                  border: OutlineInputBorder(),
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
              const SizedBox(height: 18),
              const _PrivacyCard(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _InquiryActionBar(onPressed: _submit),
    );
  }
}

/// 핵심 액션을 하단에 고정한다.
///
/// 스크롤 중간에 두면 키보드에 가리거나 한 손 조작 시 엄지가 닿지 않는다
/// (docs/AI_HANDOFF.md "Gemini 결과" 접근성 TOP 5의 4번 참고).
/// Scaffold가 키보드 높이만큼 이 바를 밀어 올리므로 입력 중에도 가려지지 않는다.
class _InquiryActionBar extends StatelessWidget {
  const _InquiryActionBar({required this.onPressed});

  final VoidCallback onPressed;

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
                        onPressed: onPressed,
                        icon: const Icon(LucideIcons.send),
                        label: const Text('주변 약국에 문의하기'),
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
        message: '일치하는 기준정보가 없어요. 제품명을 다시 확인하거나 입력한 이름으로 계속해 주세요.',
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
            TextButton(onPressed: onAction, child: Text(label)),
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
        key: Key('medicine-catalog-${medicine.productCode}'),
        onTap: onTap,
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
                    Text(
                      medicine.displayName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (medicine.supportingLabel.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        medicine.supportingLabel,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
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
