import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/pharmacy_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/auth/views/auth_screen.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_screen.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';

class PrescriptionReviewScreen extends StatelessWidget {
  const PrescriptionReviewScreen({
    required this.repository,
    required this.authRepository,
    super.key,
    this.medicineName = '타이레놀정 500mg',
  });

  final PharmacyRepository repository;
  final AuthRepository authRepository;
  final String medicineName;

  void _editMedicine(BuildContext context) {
    Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => MedicineSearchScreen(
          repository: repository,
          authRepository: authRepository,
          initialMedicine: medicineName,
        ),
      ),
    );
  }

  Future<void> _startInquiry(BuildContext context) async {
    if (authRepository.currentUser == null) {
      final authenticated = await Navigator.of(context).push<bool>(
        YakriRoute<bool>(
          builder: (_) => AuthScreen(repository: authRepository),
        ),
      );
      if (!context.mounted || authenticated != true) return;
    }

    if (!context.mounted) return;
    Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => InquiryScreen(
          medicineName: medicineName,
          repository: repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('처방전 인식 결과')),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.only(top: 20, bottom: 32),
            children: [
              const Text(
                '인식한 내용을\n직접 확인해 주세요',
                style: TextStyle(
                  color: YakriColors.inkNavy,
                  fontSize: 28,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '현재는 OCR 연결 전 화면 흐름을 확인하는 예시입니다.',
                style: TextStyle(color: YakriColors.textSecondary),
              ),
              const SizedBox(height: 24),
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(18),
                  leading: const CircleAvatar(child: Icon(Icons.medication_outlined)),
                  title: Text(medicineName),
                  subtitle: const Text('1회 1정 · 처방 내용 확인'),
                  trailing: IconButton(
                    key: const Key('edit-prescription-medicine-button'),
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: '약품명 수정',
                    onPressed: () => _editMedicine(context),
                  ),
                  onTap: () => _editMedicine(context),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const Key('confirm-prescription-button'),
                onPressed: () => _startInquiry(context),
                icon: const Icon(Icons.send_rounded),
                label: const Text('이 약으로 주변 약국에 문의하기'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
