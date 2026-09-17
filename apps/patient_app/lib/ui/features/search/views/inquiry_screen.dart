import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/pharmacy_repository.dart';
import 'package:yakri_patient/domain/models/pharmacy_response.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/features/search/view_models/medicine_search_view_model.dart';
import 'package:yakri_patient/ui/features/search/widgets/pharmacy_response_status_badge.dart';

class InquiryScreen extends StatefulWidget {
  const InquiryScreen({
    required this.medicineName,
    required this.repository,
    super.key,
  });

  final String medicineName;
  final PharmacyRepository repository;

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
      appBar: AppBar(title: const Text('약국 문의')),
      body: SafeArea(
        child: AdaptiveBody(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 360),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: switch (_viewModel.stage) {
              SearchStage.completed => _Results(
                key: const ValueKey('results'),
                medicineName: widget.medicineName,
                responses: _viewModel.responses,
              ),
              SearchStage.failed => _Failure(
                key: const ValueKey('failure'),
                message: _viewModel.errorMessage!,
                onRetry: () => _viewModel.search(widget.medicineName),
              ),
              _ => _Requesting(
                key: const ValueKey('requesting'),
                medicineName: widget.medicineName,
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _Requesting extends StatelessWidget {
  const _Requesting({required this.medicineName, super.key});
  final String medicineName;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 52,
            height: 52,
            child: CircularProgressIndicator(strokeWidth: 5),
          ),
          const SizedBox(height: 28),
          Text(
            '주변 참여 약국에\n문의하고 있어요',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          Text(medicineName, style: const TextStyle(color: YakriColors.textSecondary)),
        ],
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.medicineName, required this.responses, super.key});
  final String medicineName;
  final List<PharmacyResponse> responses;

  @override
  Widget build(BuildContext context) {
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
                  style: const TextStyle(
                    color: YakriColors.inkNavy,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$medicineName · 거리순',
                  style: const TextStyle(color: YakriColors.textSecondary),
                ),
              ],
            ),
          );
        }
        if (index == responses.length + 1) {
          return const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              '응답은 10분간 유효하며 최종 조제 가능 여부는 현장 약사가 판단합니다.',
              style: TextStyle(color: YakriColors.textSecondary, height: 1.45),
            ),
          );
        }
        final response = responses[index - 1];
        return Padding(
          key: Key('pharmacy-response-$index'),
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    label: '거리 순위 $index위',
                    excludeSemantics: true,
                    child: CircleAvatar(
                      backgroundColor: YakriColors.inkNavy,
                      foregroundColor: Colors.white,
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
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ),
        );
      },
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
          const Icon(Icons.wifi_off_rounded, size: 48),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          FilledButton(onPressed: onRetry, child: const Text('다시 시도')),
        ],
      ),
    );
  }
}
