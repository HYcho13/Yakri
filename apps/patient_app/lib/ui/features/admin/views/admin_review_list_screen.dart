import 'package:yakri_patient/ui/features/admin/widgets/project_claim_review_section.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:yakri_patient/data/repositories/admin_review_repository.dart';
import 'package:yakri_patient/domain/models/admin_review.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/admin/view_models/admin_review_view_model.dart';
import 'package:yakri_patient/ui/features/admin/widgets/admin_review_card.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_review_detail_screen.dart';

class AdminReviewListScreen extends StatefulWidget {
  const AdminReviewListScreen({super.key, required this.repository});
  final AdminReviewRepository repository;
  @override
  State<AdminReviewListScreen> createState() => _AdminReviewListScreenState();
}

class _AdminReviewListScreenState extends State<AdminReviewListScreen> with WidgetsBindingObserver {
  late final AdminReviewViewModel _model;
  ReviewStatus? _filter = ReviewStatus.pending;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _model = AdminReviewViewModel(widget.repository)..load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _model.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _model.load();
    } else {
      _model.hide();
    }
  }

  Future<void> _open(AdminApplication row) async {
    await Navigator.of(context).push(
      YakriRoute<bool>(
        builder: (_) => AdminReviewDetailScreen(repository: widget.repository, application: row),
      ),
    );
    if (mounted) await _model.load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(
      context: context,
      title: const Text('약국 가입 검토'),
      actions: [
        IconButton(tooltip: '신청 목록 새로고침', onPressed: _model.load, icon: const Icon(Icons.refresh)),
      ],
    ),
    body: SafeArea(
      child: AdaptiveBody(
        child: ListenableBuilder(
          listenable: _model,
          builder: (context, _) {
            final rows = _model.rows.where((r) => _filter == null || r.status == _filter).toList();
            return RefreshIndicator(
              onRefresh: _model.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 24),
                children: [
                  if (!_model.loading &&
                      !_model.denied &&
                      widget.repository is ProjectClaimReviewRepository)
                    ProjectClaimReviewSection(
                      repository: widget.repository as ProjectClaimReviewRepository,
                    ),
                  Text('약사 면허·소속 검토', style: Theme.of(context).textTheme.headlineLarge),
                  const SizedBox(height: 12),
                  Text(
                    '면허·본인·약국 소속을 확인한 뒤 승인해 주세요.',
                    style: TextStyle(color: context.palette.textSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _count(
                          '검토 대기',
                          _model.rows.where((r) => r.status == ReviewStatus.pending).length,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _count(
                          '승인 완료',
                          _model.rows.where((r) => r.status == ReviewStatus.approved).length,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final item in [ReviewStatus.pending, ReviewStatus.approved, null])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(item?.label ?? '전체'),
                              selected: _filter == item,
                              onSelected: (_) => setState(() => _filter = item),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_model.loading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_model.error != null)
                    AdminReviewCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            _model.denied ? Icons.lock_outline : Icons.cloud_off_outlined,
                            color: context.palette.accent,
                          ),
                          const SizedBox(height: 12),
                          Text(_model.error!),
                          const SizedBox(height: 12),
                          OutlinedButton(onPressed: _model.load, child: const Text('다시 확인')),
                        ],
                      ),
                    )
                  else if (rows.isEmpty)
                    const AdminReviewCard(
                      child: Column(
                        children: [
                          Icon(Icons.task_alt, size: 40),
                          SizedBox(height: 16),
                          Text('해당 상태의 신청이 없어요'),
                          SizedBox(height: 8),
                          Text('새 신청이 들어오면 여기에서 확인할 수 있어요.'),
                        ],
                      ),
                    ),
                  for (final row in rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Material(
                        color: context.palette.surface,
                        borderRadius: YakriRadius.lgAll,
                        child: InkWell(
                          key: ValueKey('review-${row.id}'),
                          borderRadius: YakriRadius.lgAll,
                          onTap: () => _open(row),
                          child: AdminReviewCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _badge(row.status.label),
                                    if (!row.evidenceComplete) _badge('자료 보완 필요'),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  row.pharmacyName,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  row.address,
                                  style: TextStyle(
                                    color: context.palette.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  '증빙 ···· ${row.licenseLast4}',
                                  style: TextStyle(color: context.palette.textSecondary),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        DateFormat('yyyy.MM.dd HH:mm')
                                            .format(row.createdAt.toLocal()),
                                        style: TextStyle(color: context.palette.textSecondary),
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text(
                    '최근 신청 최대 100건 · 번호 입력만으로 자격이 확인되지 않습니다.',
                    style: TextStyle(color: context.palette.textSecondary, height: 1.5),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
  Widget _badge(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: context.palette.mintSoft, borderRadius: YakriRadius.pillAll),
    child: Text(text, style: TextStyle(color: context.palette.accent)),
  );
  Widget _count(String label, int n) => AdminReviewCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: context.palette.textSecondary)),
        const SizedBox(height: 8),
        Text(
          '$n건',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(color: context.palette.accent),
        ),
      ],
    ),
  );
}
