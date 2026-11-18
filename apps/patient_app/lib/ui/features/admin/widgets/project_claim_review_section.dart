import 'dart:async';

import 'package:yakri_patient/ui/features/admin/views/admin_evidence_screen.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/admin_review_repository.dart';
import 'package:yakri_patient/domain/models/project_pharmacy_claim.dart';
import 'package:yakri_patient/domain/models/admin_review.dart';
import 'package:yakri_patient/ui/features/admin/widgets/admin_review_card.dart';

class ProjectClaimReviewSection extends StatefulWidget {
  const ProjectClaimReviewSection({super.key, required this.repository});
  final ProjectClaimReviewRepository repository;
  @override
  State<ProjectClaimReviewSection> createState() => _ProjectClaimReviewSectionState();
}

class _ProjectClaimReviewSectionState extends State<ProjectClaimReviewSection>
    with WidgetsBindingObserver {
  List<ProjectPharmacyClaim> _rows = [];
  bool _loading = true, _busy = false;
  String? _error;
  final Set<String> _checked = {};
  int _generation = 0;
  String? _selectedId;
  ProjectClaimProof? _proof;
  Timer? _proofTimer;
  bool _reading = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    _generation++;
    _proofTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    } else {
      _generation++;
      setState(() {
        _rows = [];
        _checked.clear();
        _proof = null;
      });
    }
  }

  Future<void> _load() async {
    final gen = ++_generation;
    setState(() {
      _loading = true;
      _reading = false;
      _proof = null;
      _checked.clear();
    });
    try {
      final rows = await widget.repository.projectClaims();
      if (mounted && gen == _generation) {
        setState(() {
          _rows = rows;
          if (!rows.any((r) => r.id == _selectedId)) {
            _selectedId = rows.firstOrNull?.id;
          }
          _error = null;
        });
      }
    } catch (_) {
      if (mounted && gen == _generation) {
        setState(() {
          _rows = [];
          _checked.clear();
          _error = '계정 연결 신청을 확인하지 못했어요. 관리자 권한과 연결을 확인해 주세요.';
        });
      }
    }
    if (mounted && gen == _generation) {
      setState(() => _loading = false);
    }
  }

  Future<void> _approve(ProjectPharmacyClaim claim) async {
    if (_busy ||
        claim.status == 'rejected' ||
        !claim.proofComplete ||
        !_checked.contains(claim.id)) {
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.repository.approveProjectClaim(
        claim.id,
        confirmed: true,
        version: claim.version,
      );
      if (mounted) {
        _checked.remove(claim.id);
        await _load();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = '승인을 처리하지 못했어요. 다시 확인해 주세요.');
      }
    }
    if (mounted) {
      setState(() => _busy = false);
    }
  }

  Future<void> _review(ProjectPharmacyClaim claim) async {
    if (_busy || claim.status != 'pending' || claim.approved) return;
    final needsRead = widget.repository is ProjectClaimProofReader;
    if (claim.proofComplete && (!needsRead || _proof != null) && _checked.contains(claim.id)) {
      await _approve(claim);
      return;
    }
    final next = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${claim.name} 가입 검토'),
        content: SingleChildScrollView(
          child: Text(
            !claim.proofComplete
                ? '필수 신청 자료가 누락되어 승인할 수 없어요. 미승인 사유를 작성해 검토를 완료하고, 신청자에게 자료 보완·재제출을 요청할 수 있어요.'
                : needsRead && _proof == null
                ? '신청자·증빙정보를 먼저 확인해 주세요. 확인 후 승인 확인란에 체크하거나 미승인 사유를 작성할 수 있어요.'
                : '승인하려면 신청 내용 확인란에 체크해 주세요. 미승인으로 처리하려면 사유를 작성해 주세요.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('돌아가기')),
          if (claim.proofComplete && needsRead && _proof == null)
            TextButton(
              onPressed: () => Navigator.pop(context, 'read'),
              child: const Text('신청 자료 확인'),
            ),
          if (widget.repository is ProjectClaimDecisionRepository)
            FilledButton(
              onPressed: () => Navigator.pop(context, 'reject'),
              child: const Text('미승인 처리'),
            ),
        ],
      ),
    );
    if (!mounted) return;
    if (next == 'read') await _readProof(claim);
    if (next == 'reject') await _reject(claim);
  }

  Future<void> _readProof(ProjectPharmacyClaim claim) async {
    final repo = widget.repository;
    if (repo is! ProjectClaimProofReader || _reading) {
      return;
    }
    final gen = ++_generation;
    setState(() => _reading = true);
    try {
      final proof = await (repo as ProjectClaimProofReader).projectClaimProof(claim.id);
      if (mounted && gen == _generation) {
        setState(() => _proof = proof);
        _proofTimer?.cancel();
        _proofTimer = Timer(const Duration(seconds: 55), () {
          if (mounted) {
            setState(() {
              _proof = null;
              _checked.clear();
            });
          }
        });
      }
    } catch (_) {
      if (mounted && gen == _generation) {
        setState(() => _error = '신청자 자료를 열지 못했어요. 권한과 자료 보완 상태를 확인해 주세요.');
      }
    }
    if (mounted && gen == _generation) {
      setState(() => _reading = false);
    }
  }

  Future<void> _reject(ProjectPharmacyClaim claim) async {
    final repo = widget.repository;
    if (_busy || repo is! ProjectClaimDecisionRepository || claim.status != 'pending') return;
    var draft = '';
    final note = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('검토 완료 · 미승인'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${claim.name} 신청자에게 수정할 항목을 안내해 주세요. 수정 후 다시 제출할 수 있어요.'),
                const SizedBox(height: 16),
                TextField(
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: '미승인 사유',
                    hintText: '누락되거나 수정이 필요한 자료를 적어 주세요 (5자 이상)',
                  ),
                  onChanged: (value) => update(() => draft = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
            FilledButton(
              onPressed: draft.trim().length < 5
                  ? null
                  : () => Navigator.pop(context, draft.trim()),
              child: const Text('미승인 확정'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || note == null) return;
    setState(() => _busy = true);
    try {
      await (repo as ProjectClaimDecisionRepository).rejectProjectClaim(
        claim.id,
        version: claim.version,
        note: note,
      );
      if (mounted) {
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('미승인으로 검토를 완료했어요. 신청자가 수정 후 다시 제출할 수 있어요.')));
        }
      }
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _error = error is AdminReviewException ? error.message : '반려를 처리하지 못했어요. 다시 시도해 주세요.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _evidence(String path, String title) {
    final repo = widget.repository;
    if (repo is AdminReviewRepository) {
      Navigator.of(context).push(
        YakriRoute<void>(
          builder: (_) => AdminEvidenceScreen(
            repository: repo as AdminReviewRepository,
            path: path,
            title: title,
          ),
        ),
      );
    }
  }

  Widget _badge(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: context.palette.mintSoft, borderRadius: YakriRadius.pillAll),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.palette.accent),
    ),
  );
  Widget _field(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: context.palette.textSecondary),
        ),
        const SizedBox(height: 6),
        Text(value, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5)),
      ],
    ),
  );
  Widget _metric(String label, int count) => Expanded(
    child: AdminReviewCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: context.palette.textSecondary)),
          const SizedBox(height: 8),
          Text(
            _loading ? '—' : '$count건',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: context.palette.accent),
          ),
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final selected = _rows.where((r) => r.id == _selectedId).firstOrNull;
    final needsRead = widget.repository is ProjectClaimProofReader;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('약국 계정 연결', style: Theme.of(context).textTheme.titleLarge)),
            IconButton(
              tooltip: '계정 연결 신청 새로고침',
              onPressed: _busy || _loading ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '웹에서 접수한 신청을 확인하고 문의 업무를 연결하세요.',
          style: TextStyle(color: context.palette.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            _metric('검토 대기', _rows.where((r) => !r.approved && r.status == 'pending').length),
            const SizedBox(width: 12),
            _metric('승인됨', _rows.where((r) => r.approved).length),
          ],
        ),
        const SizedBox(height: 20),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (_error != null)
          AdminReviewCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.cloud_off_outlined),
                const SizedBox(height: 12),
                Text(_error!),
                TextButton(onPressed: _busy ? null : _load, child: const Text('계정 연결 신청 새로고침')),
              ],
            ),
          ),
        if (!_loading && _rows.isEmpty && _error == null)
          const AdminReviewCard(
            child: Column(
              children: [
                Icon(Icons.task_alt, size: 36),
                SizedBox(height: 12),
                Text('계정 연결 신청이 없어요.'),
                SizedBox(height: 8),
                Text('새 신청이 들어오면 이곳에 표시됩니다.'),
              ],
            ),
          ),
        for (final row in _rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: row.id == _selectedId ? context.palette.mintSoft : context.palette.surface,
              shape: RoundedRectangleBorder(
                borderRadius: YakriRadius.lgAll,
                side: BorderSide(
                  color: row.id == _selectedId ? context.palette.accent : context.palette.border,
                ),
              ),
              child: InkWell(
                borderRadius: YakriRadius.lgAll,
                onTap: _busy
                    ? null
                    : () => setState(() {
                        _selectedId = row.id;
                        _checked.clear();
                        _proof = null;
                        _reading = false;
                        _generation++;
                      }),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _badge(
                            row.approved
                                ? '승인됨'
                                : row.status == 'rejected'
                                ? '검토 완료 · 미승인'
                                : '검토 대기',
                          ),
                          const Spacer(),
                          Icon(
                            row.id == _selectedId ? Icons.expand_less : Icons.expand_more,
                            color: context.palette.accent,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(row.name, style: Theme.of(context).textTheme.titleMedium),
                      if (!row.proofComplete) _badge('자료 보완 필요'),
                      const SizedBox(height: 6),
                      Text(
                        row.address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: context.palette.textSecondary, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (!_loading && selected != null)
          AdminReviewCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.fact_check_outlined, color: context.palette.accent),
                    const SizedBox(width: 10),
                    Expanded(child: Text('신청 상세', style: Theme.of(context).textTheme.titleLarge)),
                  ],
                ),
                const SizedBox(height: 8),
                _field('주소', selected.address),
                const Divider(),
                _field(
                  '신청 메모',
                  selected.note?.trim().isNotEmpty == true ? selected.note! : '남긴 메모가 없어요.',
                ),
                const Divider(),
                _field(
                  '진행 상태',
                  selected.approved
                      ? '프로젝트 승인 완료'
                      : selected.status == 'rejected'
                      ? '검토 완료 · 미승인'
                      : '관리자 검토 대기',
                ),
                if (selected.reviewNote != null) _field('보완 요청', selected.reviewNote!),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.palette.mintSoft,
                    borderRadius: YakriRadius.mdAll,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selected.approved ? '문의 업무가 연결되었어요' : '검토 후 승인해 주세요',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '프로젝트 약국 연결 승인입니다. 실제 약사 면허 검토는 별도입니다.',
                        style: TextStyle(color: context.palette.textSecondary, height: 1.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (!selected.proofComplete)
                  const Text(
                    '필수 자료가 없어 승인 확인란이 잠겨 있어요. 신청자 정보·사업자번호·면허·소속 증빙을 보완해야 합니다. 아래에서 반려 사유를 보내 재제출을 요청할 수 있어요.',
                  ),
                if (selected.status == 'rejected') ...[
                  const Text('검토 완료 · 미승인 — 수정·재제출 대기'),
                  if (selected.reviewNote != null) Text(selected.reviewNote!),
                ],
                if (selected.proofComplete && needsRead)
                  OutlinedButton.icon(
                    onPressed: _reading ? null : () => _readProof(selected),
                    icon: const Icon(Icons.person_search_outlined),
                    label: Text(_reading ? '확인 중…' : '신청자·증빙정보 보기'),
                  ),
                if (_proof case final proof?) ...[
                  _field('신청자 이름', proof.applicantName),
                  _field('계정 이메일', proof.email),
                  _field('연락처', proof.phone),
                  _field('생년월일 (선택)', proof.birthDate ?? '제공하지 않음'),
                  _field('사업자등록번호', proof.businessNumber),
                  _field('약사 면허번호', proof.licenseNumber),
                  OutlinedButton(
                    onPressed: () => _evidence(proof.licensePath, '면허 증빙'),
                    child: const Text('면허 증빙 보기'),
                  ),
                  OutlinedButton(
                    onPressed: () => _evidence(proof.affiliationPath, '사업자·소속 증빙'),
                    child: const Text('사업자·소속 증빙 보기'),
                  ),
                ],
                if (!selected.approved) ...[
                  const SizedBox(height: 16),
                  Material(
                    type: MaterialType.transparency,
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text('신청 내용을 검토했고 프로젝트 약국으로 승인합니다'),
                      value: _checked.contains(selected.id),
                      onChanged:
                          _busy ||
                              selected.status == 'rejected' ||
                              !selected.proofComplete ||
                              (needsRead && _proof == null)
                          ? null
                          : (value) => setState(() {
                              if (value == true) {
                                _checked.add(selected.id);
                              } else {
                                _checked.remove(selected.id);
                              }
                            }),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: ValueKey('project-approve-${selected.id}'),
                    onPressed: _busy || selected.status != 'pending'
                        ? null
                        : () => _review(selected),
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(
                      _busy
                          ? '처리 중…'
                          : _checked.contains(selected.id)
                          ? '검토 완료 · 승인'
                          : '검토하기',
                    ),
                  ),
                  if (widget.repository is ProjectClaimDecisionRepository &&
                      selected.status == 'pending') ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: ValueKey('project-reject-${selected.id}'),
                      onPressed: _busy ? null : () => _reject(selected),
                      icon: const Icon(Icons.edit_note_outlined),
                      label: const Text('미승인 처리 · 자료 보완 요청'),
                    ),
                  ],
                ],
              ],
            ),
          ),
        const SizedBox(height: 28),
        const Divider(height: 32),
      ],
    );
  }
}
