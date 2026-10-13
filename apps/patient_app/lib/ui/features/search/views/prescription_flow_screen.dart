import 'dart:typed_data';

import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_medicine_catalog_repository.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_content_switcher.dart';
import 'package:yakri_patient/ui/core/widgets/medicine_photo_reference.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/data/repositories/pharmacy_repository.dart';
import 'package:yakri_patient/data/repositories/prescription_ocr_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_setup_screen.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

enum PrescriptionFlowStage { intro, analyzing, privacyReview, review, failed }

class PrescriptionFlowScreen extends StatefulWidget {
  const PrescriptionFlowScreen({
    required this.ocrRepository,
    required this.pharmacyRepository,
    required this.authRepository,
    required this.agreementRepository,
    super.key,
    this.inquiryRepository,
    this.locationRepository,
    this.medicineCatalogRepository = const UnavailableMedicineCatalogRepository(),
  });

  final PrescriptionOcrRepository ocrRepository;
  final PharmacyRepository pharmacyRepository;
  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final InquiryRepository? inquiryRepository;
  final LocationRepository? locationRepository;
  final MedicineCatalogRepository medicineCatalogRepository;

  @override
  State<PrescriptionFlowScreen> createState() => _PrescriptionFlowScreenState();
}

class _PrescriptionFlowScreenState extends State<PrescriptionFlowScreen> {
  PrescriptionFlowStage _stage = PrescriptionFlowStage.intro;
  final List<String> _medicines = [];
  String? _errorMessage;
  int _redactedLineCount = 0;
  Uint8List? _obscuredPreviewPng;

  Future<void> _capture() async {
    setState(() {
      _stage = PrescriptionFlowStage.analyzing;
      _errorMessage = null;
      _obscuredPreviewPng = null;
    });
    try {
      final result = await widget.ocrRepository.captureAndRecognize();
      if (!mounted) return;
      if (result == null) {
        setState(() => _stage = PrescriptionFlowStage.intro);
        return;
      }
      _medicines
        ..clear()
        ..addAll(result.medicineNames);
      _redactedLineCount = result.redactedLineCount;
      _obscuredPreviewPng = result.obscuredPreviewPng;
      setState(() {
        _stage = _medicines.isEmpty
            ? PrescriptionFlowStage.failed
            : PrescriptionFlowStage.privacyReview;
        _errorMessage = _medicines.isEmpty ? '약품명을 찾지 못했어요. 다시 촬영하거나 직접 입력해 주세요.' : null;
      });
    } on PrescriptionOcrException catch (error) {
      if (!mounted) return;
      setState(() {
        _stage = PrescriptionFlowStage.failed;
        _errorMessage = error.message;
      });
    }
  }

  Future<void> _editMedicine({int? index}) async {
    final controller = TextEditingController(
      text: index == null ? '' : _medicines[index],
    );
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(index == null ? '누락된 약품 추가' : '약품명 수정'),
        content: TextField(
          key: const Key('prescription-medicine-editor'),
          controller: controller,
          autofocus: true,
          maxLength: 120,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(hintText: '처방전에 적힌 제품명을 입력하세요'),
          onSubmitted: (text) => Navigator.of(dialogContext).pop(text.trim()),
        ),
        actions: [
          TextButton(
            onPressed: YakriButtonHaptics.tap(() => Navigator.of(dialogContext).pop()),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: YakriButtonHaptics.tap(
              () => Navigator.of(dialogContext).pop(controller.text.trim()),
            ),
            child: const Text('확인'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value.isEmpty || !mounted) return;
    setState(() {
      if (index == null) {
        if (_medicines.length < 20) _medicines.add(value);
      } else {
        _medicines[index] = value;
      }
      _stage = PrescriptionFlowStage.review;
    });
  }

  Future<void> _continue() async {
    if (_medicines.isEmpty) return;
    final items = <InquiryMedicineItem>[];
    for (final name in List<String>.of(_medicines)) {
      final selected = await Navigator.of(context).push<MedicineCatalogItem>(
        YakriRoute<MedicineCatalogItem>(
          builder: (_) => MedicineSearchScreen(
            repository: widget.pharmacyRepository,
            authRepository: widget.authRepository,
            agreementRepository: widget.agreementRepository,
            medicineCatalogRepository: widget.medicineCatalogRepository,
            initialMedicine: name,
            selectionOnly: true,
          ),
        ),
      );
      if (!mounted || selected == null) return;
      items.add(
        InquiryMedicineItem(
          displayName: selected.displayName,
          productCode: selected.productCode,
          ingredientCode: selected.ingredientCode,
          dosageForm: selected.dosageForm,
          strength: selected.strength,
        ),
      );
    }
    await Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => InquirySetupScreen(
          medicineName: items.first.displayName,
          medicineItems: items,
          repository: widget.pharmacyRepository,
          authRepository: widget.authRepository,
          agreementRepository: widget.agreementRepository,
          inquiryRepository: widget.inquiryRepository,
          locationRepository: widget.locationRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(
      context: context,
      title: Text(switch (_stage) {
        PrescriptionFlowStage.intro => '처방전 촬영 안내',
        PrescriptionFlowStage.analyzing => '개인정보 보호 처리',
        PrescriptionFlowStage.privacyReview => '개인정보 제외 확인',
        PrescriptionFlowStage.review => '인식 결과 확인',
        PrescriptionFlowStage.failed => '처방전 다시 확인',
      }),
    ),
    body: SafeArea(
      child: YakriContentSwitcher(
        child: switch (_stage) {
          PrescriptionFlowStage.intro => _Intro(onCapture: _capture),
          PrescriptionFlowStage.analyzing => const _Analyzing(),
          PrescriptionFlowStage.privacyReview => _PrivacyReview(
            medicineCount: _medicines.length,
            redactedLineCount: _redactedLineCount,
            obscuredPreviewPng: _obscuredPreviewPng,
            onContinue: () => setState(() {
              _obscuredPreviewPng = null;
              _stage = PrescriptionFlowStage.review;
            }),
          ),
          PrescriptionFlowStage.review => _Review(
            medicines: _medicines,
            redactedLineCount: _redactedLineCount,
            onEdit: (index) => _editMedicine(index: index),
            onRemove: (index) => setState(() => _medicines.removeAt(index)),
            onAdd: _editMedicine,
            onContinue: _continue,
          ),
          PrescriptionFlowStage.failed => _Failed(
            message: _errorMessage ?? '처방전 글자를 판독하지 못했어요.',
            onRetry: _capture,
            onManual: _editMedicine,
          ),
        },
      ),
    ),
  );
}

class _Intro extends StatelessWidget {
  const _Intro({required this.onCapture});

  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) => AdaptiveBody(
    key: const ValueKey('prescription-intro'),
    child: ListView(
      padding: const EdgeInsets.symmetric(vertical: 24),
      children: [
        Text(
          'ON-DEVICE OCR',
          style: TextStyle(
            color: context.palette.success,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '처방전 전체가 보이게\n촬영해 주세요',
          style: TextStyle(
            color: context.palette.textPrimary,
            fontSize: 30,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '빛 반사를 피하고 종이를 평평하게 놓으면 인식률이 높아져요.',
          style: TextStyle(color: context.palette.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 28),
        const _GuideFrame(),
        const SizedBox(height: 18),
        const _PrivacyCard(),
        const SizedBox(height: 26),
        FilledButton.icon(
          key: const Key('start-prescription-camera-button'),
          onPressed: YakriButtonHaptics.tap(onCapture),
          icon: const Icon(LucideIcons.camera),
          label: const Text('카메라 열기'),
        ),
      ],
    ),
  );
}

class _GuideFrame extends StatelessWidget {
  const _GuideFrame();

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1.4,
    child: Container(
      decoration: BoxDecoration(
        color: context.palette.band,
        borderRadius: BorderRadius.circular(YakriRadius.xl),
      ),
      child: Center(
        child: Container(
          width: 210,
          height: 145,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: YakriColors.mint, width: 3),
            borderRadius: BorderRadius.circular(YakriRadius.sm),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.clipboardPlus, size: 24),
              Spacer(),
              Divider(),
              Divider(),
              Divider(),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: context.palette.roadIvory,
      borderRadius: BorderRadius.circular(YakriRadius.md),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(LucideIcons.shield),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            '원본 사진은 기기에서 판독 후 삭제합니다. 미리보기는 사진 전체를 알아볼 수 없게 가리고, 이름·주민번호·주소 등으로 보이는 줄은 약품 후보에서 제외합니다. 보내기 전에 결과를 직접 확인해 주세요.',
            style: TextStyle(height: 1.5),
          ),
        ),
      ],
    ),
  );
}

class _Analyzing extends StatelessWidget {
  const _Analyzing();

  @override
  Widget build(BuildContext context) => Center(
    key: const ValueKey('prescription-analyzing'),
    child: Semantics(
      liveRegion: true,
      label: '기기에서 처방전을 분석하고 민감정보를 제외하는 중',
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 22),
          Text('기기에서 약품명을 확인하고 있어요'),
          SizedBox(height: 6),
          Text('이미지는 서버로 전송하지 않습니다'),
        ],
      ),
    ),
  );
}

class _PrivacyReview extends StatelessWidget {
  const _PrivacyReview({
    required this.medicineCount,
    required this.redactedLineCount,
    required this.obscuredPreviewPng,
    required this.onContinue,
  });

  final int medicineCount;
  final int redactedLineCount;
  final Uint8List? obscuredPreviewPng;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => AdaptiveBody(
    key: const ValueKey('prescription-privacy-review'),
    child: ListView(
      padding: const EdgeInsets.symmetric(vertical: 24),
      children: [
        Text(
          '개인정보로 보이는\n줄을 제외했어요',
          style: TextStyle(
            color: context.palette.textPrimary,
            fontSize: 30,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '원본 이미지는 기기에서 판독을 마친 즉시 삭제했습니다.',
          style: TextStyle(color: context.palette.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 18),
        Container(
          key: const Key('obscured-prescription-preview'),
          height: 210,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: context.palette.band,
            borderRadius: BorderRadius.circular(YakriRadius.md),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (obscuredPreviewPng != null)
                Image.memory(
                  obscuredPreviewPng!,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none,
                  excludeFromSemantics: true,
                ),
              ColoredBox(color: context.palette.band.withValues(alpha: 0.6)),
              Center(
                child: Semantics(
                  label: '원본 사진 전체를 가린 미리보기',
                  child: Text(
                    '원본 전체 가림',
                    style: TextStyle(
                      color: context.palette.onBand,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: context.palette.band,
            borderRadius: BorderRadius.circular(YakriRadius.xl),
          ),
          child: Column(
            children: [
              const Icon(LucideIcons.shield, color: YakriColors.mint, size: 48),
              const SizedBox(height: 18),
              _PrivacyResultRow(label: '민감정보로 제외한 줄', value: '$redactedLineCount개'),
              Divider(color: context.palette.border, height: 28),
              _PrivacyResultRow(label: '확인이 필요한 약품', value: '$medicineCount개'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _PrivacyCard(),
        const SizedBox(height: 26),
        FilledButton.icon(
          key: const Key('confirm-prescription-privacy-button'),
          onPressed: YakriButtonHaptics.tap(onContinue),
          icon: const Icon(LucideIcons.check),
          label: const Text('약품명 후보 확인하기'),
        ),
      ],
    ),
  );
}

class _PrivacyResultRow extends StatelessWidget {
  const _PrivacyResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(label, style: TextStyle(color: context.palette.onBandMuted)),
      ),
      Text(
        value,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
      ),
    ],
  );
}

class _Review extends StatelessWidget {
  const _Review({
    required this.medicines,
    required this.redactedLineCount,
    required this.onEdit,
    required this.onRemove,
    required this.onAdd,
    required this.onContinue,
  });

  final List<String> medicines;
  final int redactedLineCount;
  final ValueChanged<int> onEdit;
  final ValueChanged<int> onRemove;
  final VoidCallback onAdd;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => AdaptiveBody(
    key: const ValueKey('prescription-review-list'),
    child: ListView(
      padding: const EdgeInsets.symmetric(vertical: 24),
      children: [
        Text(
          '약품명을 하나씩 확인해 주세요',
          style: TextStyle(
            color: context.palette.textPrimary,
            fontSize: 26,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '민감정보로 판단한 $redactedLineCount개 줄은 결과에서 제외했습니다.',
          style: TextStyle(color: context.palette.textSecondary),
        ),
        const SizedBox(height: 20),
        for (var index = 0; index < medicines.length; index++) ...[
          Card(
            child: ListTile(
              leading: CircleAvatar(child: Text('${index + 1}')),
              title: Text(medicines[index]),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('사용자 확인 필요'),
                  MedicinePhotoReference(name: medicines[index]),
                ],
              ),
              trailing: PopupMenuButton<String>(
                onOpened: YakriButtonHaptics.activate,
                enableFeedback: false,
                onSelected: YakriButtonHaptics.selection(
                  (value) => value == 'edit' ? onEdit(index) : onRemove(index),
                ),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('약품명 수정')),
                  PopupMenuItem(value: 'remove', child: Text('이 약품 삭제')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        OutlinedButton.icon(
          key: const Key('add-prescription-medicine-button'),
          onPressed: YakriButtonHaptics.tap(medicines.length >= 20 ? null : onAdd),
          icon: const Icon(LucideIcons.plus),
          label: const Text('누락된 약품 추가'),
        ),
        const SizedBox(height: 20),
        FilledButton(
          key: const Key('confirm-prescription-list-button'),
          onPressed: YakriButtonHaptics.tap(medicines.isEmpty ? null : onContinue),
          child: const Text('확인한 약품으로 계속하기'),
        ),
      ],
    ),
  );
}

class _Failed extends StatelessWidget {
  const _Failed({
    required this.message,
    required this.onRetry,
    required this.onManual,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) => AdaptiveBody(
    key: const ValueKey('prescription-failed'),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.scanText, size: 54),
          const SizedBox(height: 18),
          const Text('처방전 글자를 판독하지 못했어요'),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 22),
          FilledButton(onPressed: YakriButtonHaptics.tap(onRetry), child: const Text('다시 촬영하기')),
          TextButton(onPressed: YakriButtonHaptics.tap(onManual), child: const Text('약품명 직접 입력하기')),
        ],
      ),
    ),
  );
}
