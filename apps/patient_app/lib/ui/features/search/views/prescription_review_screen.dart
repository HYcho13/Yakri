import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/pharmacy_repository.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_setup_screen.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class PrescriptionReviewScreen extends StatelessWidget {
  const PrescriptionReviewScreen({
    required this.repository,
    required this.authRepository,
    required this.agreementRepository,
    required this.medicineCatalogRepository,
    super.key,
    this.medicineName = '타이레놀정 500mg',
  });

  final PharmacyRepository repository;
  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final MedicineCatalogRepository medicineCatalogRepository;
  final String medicineName;

  void _editMedicine(BuildContext context) {
    Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => MedicineSearchScreen(
          repository: repository,
          authRepository: authRepository,
          agreementRepository: agreementRepository,
          medicineCatalogRepository: medicineCatalogRepository,
          initialMedicine: medicineName,
        ),
      ),
    );
  }

  Future<void> _startInquiry(BuildContext context) async {
    Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => InquirySetupScreen(
          medicineName: medicineName,
          repository: repository,
          authRepository: authRepository,
          agreementRepository: agreementRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: YakriAppBar(context: context, title: const Text('처방전 인식 결과')),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.only(top: 20, bottom: 32),
            children: [
              Text(
                '인식한 내용을\n직접 확인해 주세요',
                style: TextStyle(
                  color: context.palette.textPrimary,
                  fontSize: 28,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '현재는 OCR 연결 전 화면 흐름을 확인하는 예시입니다.',
                style: TextStyle(color: context.palette.textSecondary),
              ),
              const SizedBox(height: 24),
              _PrescriptionMedicineRow(
                medicineName: medicineName,
                onEdit: () => _editMedicine(context),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const Key('confirm-prescription-button'),
                onPressed: () => _startInquiry(context),
                icon: const Icon(LucideIcons.send),
                label: const Text('이 약으로 주변 약국에 문의하기'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 인식된 약품 한 줄.
///
/// 카드 전체를 하나의 탭 영역으로 두면 약품이 여러 개일 때 어떤 항목을 조작하는지
/// 모호해진다(docs/AI_HANDOFF.md "Gemini 결과" 접근성 TOP 5의 5번 참고).
/// 수정은 48x48dp 이상의 독립 버튼 하나로만 받는다.
class _PrescriptionMedicineRow extends StatelessWidget {
  const _PrescriptionMedicineRow({
    required this.medicineName,
    required this.onEdit,
  });

  final String medicineName;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
        child: Row(
          children: [
            const CircleAvatar(child: Icon(LucideIcons.pill)),
            const SizedBox(width: 14),
            Expanded(
              child: Semantics(
                label: '인식된 약품 $medicineName, 1회 1정, 처방 내용 확인 필요',
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      medicineName,
                      style: TextStyle(
                        color: context.palette.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '1회 1정 · 처방 내용 확인',
                      style: TextStyle(
                        color: context.palette.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              key: const Key('edit-prescription-medicine-button'),
              icon: const Icon(LucideIcons.pencil),
              tooltip: '약품명 수정',
              onPressed: onEdit,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
          ],
        ),
      ),
    );
  }
}
