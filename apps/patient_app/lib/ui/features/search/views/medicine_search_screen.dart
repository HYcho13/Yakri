import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/pharmacy_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/auth/inquiry_access_gate.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_screen.dart';

class MedicineSearchScreen extends StatefulWidget {
  const MedicineSearchScreen({
    required this.repository,
    required this.authRepository,
    required this.agreementRepository,
    super.key,
    this.initialMedicine,
  });

  final PharmacyRepository repository;
  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final String? initialMedicine;

  @override
  State<MedicineSearchScreen> createState() => _MedicineSearchScreenState();
}

class _MedicineSearchScreenState extends State<MedicineSearchScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialMedicine);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final medicine = _controller.text.trim();
    if (medicine.isEmpty) return;

    final canContinue = await ensureInquiryAccess(
      context: context,
      authRepository: widget.authRepository,
      agreementRepository: widget.agreementRepository,
    );
    if (!mounted || !canContinue) return;

    Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => InquiryScreen(
          medicineName: medicine,
          repository: widget.repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('약품명 확인')),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.only(top: 20, bottom: 32),
            children: [
              const Text(
                '찾을 약의 이름을\n확인해 주세요',
                style: TextStyle(
                  color: YakriColors.inkNavy,
                  fontSize: 28,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '처방전에 적힌 제품명과 용량을 함께 입력하면 약국이 확인하기 쉬워요.',
                style: TextStyle(color: YakriColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 28),
              TextField(
                key: const Key('medicine-name-field'),
                controller: _controller,
                autofocus: widget.initialMedicine == null,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: '약품명',
                  hintText: '예: 타이레놀정 500mg',
                  prefixIcon: Icon(Icons.medication_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('start-inquiry-button'),
                onPressed: _submit,
                icon: const Icon(Icons.send_rounded),
                label: const Text('주변 약국에 문의하기'),
              ),
              const SizedBox(height: 18),
              const _PrivacyCard(),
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
            Icon(Icons.lock_outline_rounded, size: 21),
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
