import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';
import 'package:yakri_patient/ui/features/search/views/prescription_review_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Yakri',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            tooltip: '알림',
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 32),
            children: [
              const Text(
                '헛걸음 없이\n확인하고 방문하세요',
                style: TextStyle(
                  color: YakriColors.inkNavy,
                  fontSize: 30,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '주변 참여 약국에 처방약 조제 상담 가능 여부를 한 번에 문의해요.',
                style: TextStyle(color: YakriColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 28),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.document_scanner_outlined, size: 36),
                      const SizedBox(height: 16),
                      Text(
                        '처방전으로 찾기',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '이미지는 기기에서 읽고, 확인한 약품 정보만 문의에 사용합니다.',
                        style: TextStyle(
                          color: YakriColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        key: const Key('prescription-search-button'),
                        onPressed: () => Navigator.of(context).push(
                          YakriRoute<void>(
                            builder: (_) => PrescriptionReviewScreen(
                              repository: const MockPharmacyRepository(),
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('처방전 촬영하기'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                key: const Key('direct-search-button'),
                onPressed: () => Navigator.of(context).push(
                  YakriRoute<void>(
                    builder: (_) => MedicineSearchScreen(
                      repository: const MockPharmacyRepository(),
                    ),
                  ),
                ),
                icon: const Icon(Icons.search_rounded),
                label: const Text('약품명 직접 검색'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              const SizedBox(height: 24),
              const _SafetyNotice(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SafetyNotice extends StatelessWidget {
  const _SafetyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: YakriColors.roadIvory,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              '앱의 정보는 방문 전 확인을 돕습니다. 최종 조제와 대체조제 판단은 현장 약사에게 있습니다.',
              style: TextStyle(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}
