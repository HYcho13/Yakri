import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:yakri_patient/data/repositories/admin_review_repository.dart';
import 'package:yakri_patient/domain/models/admin_review.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/admin/widgets/admin_review_card.dart';
import 'package:yakri_patient/ui/features/admin/view_models/admin_review_detail_view_model.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_evidence_screen.dart';

class AdminReviewDetailScreen extends StatefulWidget {
  const AdminReviewDetailScreen({super.key, required this.repository, required this.application});
  final AdminReviewRepository repository;
  final AdminApplication application;
  @override
  State<AdminReviewDetailScreen> createState() => _AdminReviewDetailScreenState();
}

class _AdminReviewDetailScreenState extends State<AdminReviewDetailScreen>
    with WidgetsBindingObserver {
  late final AdminReviewDetailViewModel _model;
  final _note = TextEditingController();
  bool _confirming = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _model = AdminReviewDetailViewModel(widget.repository, widget.application);
    _note.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _note.dispose();
    _model.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _model.resume();
    } else {
      _model.pause();
    }
  }

  Future<void> _decide(AdminDecision decision) async {
    if (_confirming || !_model.canSubmit(decision, _note.text)) return;
    _confirming = true;
    final label = switch (decision) {
      AdminDecision.approve => '승인',
      AdminDecision.reject => '보완 요청',
      AdminDecision.revoke => '권한 철회',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$label 결과를 저장할까요?'),
        content: Text(
          decision == AdminDecision.approve
              ? '해당 약국의 문의 응답 권한이 연결됩니다. 면허·본인·소속 확인을 완료했는지 확인해 주세요.'
              : '검토 안내가 신청자에게 표시됩니다. 권한 철회는 다음 서버 요청부터 적용됩니다.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('돌아가기')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(label)),
        ],
      ),
    );
    _confirming = false;
    if (!mounted || confirmed != true) return;
    if (await _model.submit(decision, _note.text) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label 결과를 저장했어요.')));
      Navigator.pop(context, true);
    }
  }

  Future<void> _evidence(String path, String title) async {
    await Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) =>
            AdminEvidenceScreen(repository: widget.repository, path: path, title: title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: const Text('가입 신청 확인')),
    body: SafeArea(
      child: AdaptiveBody(
        child: ListenableBuilder(
          listenable: _model,
          builder: (context, _) {
            final row = widget.application;
            if (_model.paused) return const Center(child: Text('관리자 권한을 확인하고 있어요.'));
            return ListView(
              padding: const EdgeInsets.symmetric(vertical: 24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Text(row.pharmacyName, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 12),
                Text(
                  row.address,
                  style: TextStyle(color: context.palette.textSecondary, height: 1.5),
                ),
                const SizedBox(height: 24),
                AdminReviewCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.status.label,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(color: context.palette.accent),
                      ),
                      const SizedBox(height: 16),
                      _line('제출 증빙 번호', '···· ${row.licenseLast4}'),
                      _line('신청일', DateFormat('yyyy.MM.dd HH:mm').format(row.createdAt.toLocal())),
                      _line(
                        '공식 사업자 확인',
                        row.businessVerifiedAt == null
                            ? '확인 자료 없음'
                            : DateFormat('yyyy.MM.dd HH:mm')
                                  .format(row.businessVerifiedAt!.toLocal()),
                      ),
                      _line('면허·소속 자료', row.evidenceComplete ? '첨부 완료' : '보완 필요 · 승인 불가'),
                      if (row.note != null) _line('이전 검토 안내', row.note!),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (_model.error != null) ...[
                  AdminReviewCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_model.error!, style: TextStyle(color: context.palette.danger)),
                        if (_model.denied || _model.conflict)
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('목록에서 다시 확인'),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                if (!_model.denied) ...[
                  Text('증빙 확인', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  AdminReviewCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '자료 열람은 기록됩니다. 개인정보는 필요한 범위에서 확인해 주세요.',
                          style: TextStyle(color: context.palette.textSecondary, height: 1.5),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          key: const Key('admin-reveal-proof'),
                          onPressed: _model.busy ? null : _model.reveal,
                          icon: const Icon(Icons.visibility_outlined),
                          label: Text(_model.busy ? '확인 중…' : '면허 번호·증빙 확인'),
                        ),
                        if (_model.proof != null) ...[
                          const SizedBox(height: 20),
                          _line('면허에 기재된 이름', _model.proof!.applicantName ?? '미첨부'),
                          _line('제출 증빙 번호', _model.proof!.licenseNumber),
                          _line('신청 계정', _model.proof!.email ?? '기존 자료 없음'),
                          _line('연락처', _model.proof!.phone ?? '기존 신청 · 자료 보완 필요'),
                          _line('생년월일 (선택)', _model.proof!.birthDate ?? '제공하지 않음'),
                          _line('사업자등록번호', _model.proof!.businessNumber ?? '기존 자료 없음'),
                          if (_model.proof!.licensePath != null)
                            FilledButton.tonalIcon(
                              onPressed: () => _evidence(_model.proof!.licensePath!, '면허 증빙'),
                              icon: const Icon(Icons.description_outlined),
                              label: const Text('면허 증빙 열기'),
                            ),
                          if (_model.proof!.affiliationPath != null)
                            FilledButton.tonalIcon(
                              onPressed: () =>
                                  _evidence(_model.proof!.affiliationPath!, '약국 소속 자료'),
                              icon: const Icon(Icons.business_outlined),
                              label: const Text('약국 소속 자료 열기'),
                            ),
                          TextButton(onPressed: _model.hideProof, child: const Text('상세 정보 숨기기')),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('자동 면허조회가 아닙니다. 공식 진위 확인 결과와 본인·약국 소속 대조 근거를 남겨 주세요.'),
                  const SizedBox(height: 16),
                  if (row.status == ReviewStatus.pending) ...[
                    Text('승인 전 확인', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    for (final item in [
                      (0, '면허 증빙의 진위를 확인했어요', _model.licenseVerified),
                      (1, '신청자 본인과 면허 소유자가 일치해요', _model.identityVerified),
                      (2, '해당 약국의 소속을 확인했어요', _model.affiliationVerified),
                    ])
                      CheckboxListTile(
                        key: ValueKey('admin-check-${item.$1}'),
                        contentPadding: EdgeInsets.zero,
                        value: item.$3,
                        onChanged: _model.busy || _model.conflict
                            ? null
                            : (v) => _model.check(item.$1, v ?? false),
                        title: Text(item.$2),
                      ),
                  ],
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('admin-review-note'),
                    controller: _note,
                    enabled: !_model.busy && !_model.conflict,
                    maxLength: 500,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: '검토 결과·보완 안내',
                      hintText: '확인 방법과 결과를 5자 이상 적어 주세요. 전체 면허번호·주민등록번호는 적지 마세요.',
                    ),
                  ),
                  Text(
                    '이 안내는 신청자에게도 표시됩니다.',
                    style: TextStyle(color: context.palette.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  if (row.status == ReviewStatus.pending) ...[
                    FilledButton.icon(
                      key: const Key('admin-approve'),
                      onPressed: _model.canSubmit(AdminDecision.approve, _note.text)
                          ? () => _decide(AdminDecision.approve)
                          : null,
                      icon: const Icon(Icons.verified_outlined),
                      label: const Text('확인 완료·승인'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      key: const Key('admin-reject'),
                      onPressed: _model.canSubmit(AdminDecision.reject, _note.text)
                          ? () => _decide(AdminDecision.reject)
                          : null,
                      child: const Text('보완 요청·반려'),
                    ),
                  ] else if (row.status == ReviewStatus.approved)
                    OutlinedButton(
                      key: const Key('admin-revoke'),
                      onPressed: _model.canSubmit(AdminDecision.revoke, _note.text)
                          ? () => _decide(AdminDecision.revoke)
                          : null,
                      child: const Text('해당 약국 응답 권한 철회'),
                    ),
                ],
                const SizedBox(height: 32),
              ],
            );
          },
        ),
      ),
    ),
  );
  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: context.palette.textSecondary)),
        const SizedBox(height: 6),
        Text(value, style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
}
