import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_content_switcher.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/data/repositories/pharmacy_repository.dart';
import 'package:yakri_patient/domain/models/pharmacy_response.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/features/search/view_models/medicine_search_view_model.dart';
import 'package:yakri_patient/ui/features/search/widgets/pharmacy_response_status_badge.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

class InquiryScreen extends StatefulWidget {
  const InquiryScreen({
    required this.medicineName,
    required this.repository,
    super.key,
    this.radiusMeters = 1000,
    this.targetCount = 5,
  });

  final String medicineName;
  final PharmacyRepository repository;
  final int radiusMeters;
  final int targetCount;

  @override
  State<InquiryScreen> createState() => _InquiryScreenState();
}

class _InquiryScreenState extends State<InquiryScreen> {
  late final MedicineSearchViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = MedicineSearchViewModel(widget.repository)..addListener(_refresh);
    _viewModel.search(widget.medicineName);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _viewModel.removeListener(_refresh);
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: YakriAppBar(context: context, title: const Text('약국 문의')),
      body: SafeArea(
        child: AdaptiveBody(
          child: YakriContentSwitcher(
            child: switch (_viewModel.stage) {
              SearchStage.completed => _Results(
                key: const ValueKey('results'),
                medicineName: widget.medicineName,
                responses: _viewModel.responses,
                radiusMeters: widget.radiusMeters,
                targetCount: widget.targetCount,
              ),
              SearchStage.failed => _Failure(
                key: const ValueKey('failure'),
                message: _viewModel.errorMessage!,
                onRetry: () => _viewModel.search(widget.medicineName),
              ),
              _ => _Requesting(
                key: const ValueKey('requesting'),
                medicineName: widget.medicineName,
                targetCount: widget.targetCount,
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _Requesting extends StatelessWidget {
  const _Requesting({
    required this.medicineName,
    required this.targetCount,
    super.key,
  });

  final String medicineName;
  final int targetCount;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('inquiry-requesting'),
      padding: const EdgeInsets.symmetric(vertical: 28),
      children: [
        Text(
          'INQUIRY SENT',
          style: TextStyle(
            color: context.palette.success,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '약국 $targetCount곳에\n보냈어요',
          style: TextStyle(
            color: context.palette.textPrimary,
            fontSize: 30,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          medicineName,
          style: TextStyle(color: context.palette.textSecondary),
        ),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: context.palette.band,
            borderRadius: BorderRadius.circular(YakriRadius.xl),
          ),
          child: Column(
            children: [
              Text(
                '남은 시간',
                style: TextStyle(color: context.palette.onBandMuted),
              ),
              const SizedBox(height: 8),
              const Text(
                '09:42',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 20),
              ClipRRect(
                borderRadius: BorderRadius.circular(YakriRadius.pill),
                child: LinearProgressIndicator(
                  value: .03,
                  minHeight: 7,
                  backgroundColor: context.palette.surfaceMuted,
                  color: context.palette.accent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _InquiryMetric(value: '$targetCount', label: '곳 보냄'),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: _InquiryMetric(value: '2', label: '곳 확인 중'),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: _InquiryMetric(value: '0', label: '곳 응답'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.palette.mintSoft,
            borderRadius: BorderRadius.circular(YakriRadius.md),
          ),
          child: const Row(
            children: [
              Icon(LucideIcons.clock, size: 20),
              SizedBox(width: 10),
              Expanded(child: Text('이 지역은 보통 3분 안에 첫 응답이 와요')),
            ],
          ),
        ),
        const SizedBox(height: 18),
        TextButton(
          onPressed: YakriButtonHaptics.tap(() => Navigator.of(context).maybePop()),
          child: const Text('문의 취소'),
        ),
      ],
    );
  }
}

class _InquiryMetric extends StatelessWidget {
  const _InquiryMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(YakriRadius.md),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: context.palette.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({
    required this.medicineName,
    required this.responses,
    required this.radiusMeters,
    required this.targetCount,
    super.key,
  });

  final String medicineName;
  final List<PharmacyResponse> responses;
  final int radiusMeters;
  final int targetCount;

  @override
  Widget build(BuildContext context) {
    if (responses.isEmpty) {
      return _EmptyResults(medicineName: medicineName);
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 20, bottom: 32),
      itemCount: responses.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${responses.length}곳이 응답했어요',
                  style: TextStyle(
                    color: context.palette.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$medicineName · 반경 ${radiusMeters ~/ 1000}km',
                  style: TextStyle(color: context.palette.textSecondary),
                ),
                const SizedBox(height: 12),
                Text(
                  '$targetCount곳에 문의 · ${responses.length}곳 응답',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 5),
                Text(
                  '가까운 순서로 보여드립니다. 순서를 바꾸는 광고나 추천은 없습니다.',
                  style: TextStyle(color: context.palette.textSecondary, height: 1.45),
                ),
              ],
            ),
          );
        }
        if (index == responses.length + 1) {
          return Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              '응답은 10분간 유효하며 최종 조제 가능 여부는 현장 약사가 판단합니다.',
              style: TextStyle(color: context.palette.textSecondary, height: 1.45),
            ),
          );
        }
        final response = responses[index - 1];
        return Padding(
          key: Key('pharmacy-response-$index'),
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              enableFeedback: false,
              onTap: () {},
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      label: '거리 순위 $index위',
                      excludeSemantics: true,
                      child: CircleAvatar(
                        backgroundColor: context.palette.fillStrong,
                        foregroundColor: context.palette.onFillStrong,
                        child: Text('$index'),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            response.name,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 5),
                          Text('${response.distanceLabel} · ${response.respondedMinutesAgo}분 전 응답'),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              PharmacyResponseStatusBadge(
                                status: response.status,
                                label: response.statusLabel,
                              ),
                              const PharmacySourceTag(),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(LucideIcons.chevronRight),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({required this.medicineName});

  final String medicineName;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('inquiry-empty-results'),
      padding: const EdgeInsets.symmetric(vertical: 48),
      children: [
        Icon(
          LucideIcons.searchCheck,
          size: 56,
          color: context.palette.textSecondary,
        ),
        const SizedBox(height: 20),
        Text(
          '아직 확인된 응답이 없어요',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '$medicineName에 응답한 참여 약국이 없습니다.\n'
          '잠시 후 다시 확인하거나 주변 약국에 직접 전화해 주세요.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.palette.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          '최종 조제 가능 여부는 방문 전 약국에 다시 확인해 주세요.',
          textAlign: TextAlign.center,
          style: TextStyle(color: context.palette.textSecondary, height: 1.45),
        ),
      ],
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.message, required this.onRetry, super.key});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(LucideIcons.wifiOff, size: 48),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          FilledButton(onPressed: YakriButtonHaptics.tap(onRetry), child: const Text('다시 시도')),
        ],
      ),
    );
  }
}
