import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/operations_repository.dart';
import 'package:yakri_patient/domain/models/admin_operations.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/features/admin/widgets/admin_review_card.dart';
import 'package:yakri_patient/ui/features/admin/view_models/operations_list_view_model.dart';

String moduleTitle(AdminModule kind) => switch (kind) {
  AdminModule.inquiries => '문의 관리',
  AdminModule.pharmacies => '약국 관리',
  AdminModule.support => '고객 문의(CS)',
  AdminModule.history => '운영 기록',
};

class AdminOperationsScreen extends StatefulWidget {
  const AdminOperationsScreen({super.key, required this.repository, required this.kind});
  final OperationsRepository repository;
  final AdminModule kind;
  @override
  State<AdminOperationsScreen> createState() => _AdminOperationsScreenState();
}

class _AdminOperationsScreenState extends State<AdminOperationsScreen> with WidgetsBindingObserver {
  late final OperationsListViewModel _model;
  final _search = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _model = OperationsListViewModel(widget.repository, kind: widget.kind)..load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _model.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _model.load(search: _search.text);
    } else {
      _model.hide();
    }
  }

  Future<void> _open(OperationItem item) async {
    await Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => AdminOperationDetailScreen(
          repository: widget.repository,
          kind: widget.kind,
          item: item,
        ),
      ),
    );
    if (mounted) await _model.load(search: _search.text);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(
      context: context,
      title: Text(moduleTitle(widget.kind)),
      actions: [
        IconButton(
          tooltip: '새로고침',
          onPressed: () => _model.load(search: _search.text),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: SafeArea(
      child: AdaptiveBody(
        child: ListenableBuilder(
          listenable: _model,
          builder: (context, _) => (RefreshIndicator(
            onRefresh: () => _model.load(search: _search.text),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 24),
              children: [
                Text(moduleTitle(widget.kind), style: Theme.of(context).textTheme.headlineLarge),
                const SizedBox(height: 12),
                Text(switch (widget.kind) {
                  AdminModule.inquiries => '약국 문의의 진행 상태를 확인하고 문제 문의를 처리하세요.',
                  AdminModule.pharmacies => '신규 문의 접수·응답 제한과 운영 재개를 관리하세요.',
                  AdminModule.support => '고객의 문의 내용과 운영 답변을 관리하세요.',
                  AdminModule.history => '열람·운영 변경 기록을 확인하세요.',
                }, style: TextStyle(color: context.palette.textSecondary, height: 1.5)),
                const SizedBox(height: 24),
                if (widget.kind == AdminModule.pharmacies) ...[
                  TextField(
                    controller: _search,
                    decoration: const InputDecoration(labelText: '약국명·주소 검색'),
                    maxLength: 100,
                    onSubmitted: (_) => _model.load(search: _search.text),
                  ),
                  OutlinedButton(
                    onPressed: () => _model.load(search: _search.text),
                    child: const Text('약국 검색'),
                  ),
                  const SizedBox(height: 20),
                ],
                if (_model.loading)
                  const Center(
                    child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()),
                  )
                else if (_model.error != null)
                  AdminReviewCard(
                    child: Column(
                      children: [
                        Text(_model.error!),
                        OutlinedButton(
                          onPressed: () => _model.load(search: _search.text),
                          child: const Text('다시 확인'),
                        ),
                      ],
                    ),
                  )
                else if (_model.rows.isEmpty)
                  const AdminReviewCard(child: Text('표시할 항목이 없어요.')),
                for (final item in _model.rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Material(
                      color: context.palette.surface,
                      borderRadius: YakriRadius.lgAll,
                      child: InkWell(
                        key: ValueKey('operation-${item.id}'),
                        borderRadius: YakriRadius.lgAll,
                        onTap: () => _open(item),
                        child: AdminReviewCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                operationStatus(item.status),
                                style: TextStyle(color: context.palette.accent),
                              ),
                              const SizedBox(height: 10),
                              Text(item.title, style: Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 8),
                              Text(
                                item.subtitle,
                                style: TextStyle(color: context.palette.textSecondary),
                              ),
                              if (item.data['expires_at'] is String &&
                                  DateTime.tryParse(item.data['expires_at'] as String)
                                          ?.isBefore(DateTime.now()) ==
                                      true &&
                                  ['queued', 'received'].contains(item.status))
                                const Text('응답 기한이 지났어요.'),
                              const SizedBox(height: 12),
                              const Align(
                                alignment: Alignment.centerRight,
                                child: Icon(Icons.chevron_right),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  '최대 100건 · 새로고침으로 최신 상태를 확인하세요.',
                  style: TextStyle(color: context.palette.textSecondary),
                ),
              ],
            ),
          )),
        ),
      ),
    ),
  );
}

class AdminOperationDetailScreen extends StatefulWidget {
  const AdminOperationDetailScreen({
    super.key,
    required this.repository,
    required this.kind,
    required this.item,
  });
  final OperationsRepository repository;
  final AdminModule kind;
  final OperationItem item;
  @override
  State<AdminOperationDetailScreen> createState() => _AdminOperationDetailScreenState();
}

class _AdminOperationDetailScreenState extends State<AdminOperationDetailScreen>
    with WidgetsBindingObserver {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true, _busy = false, _blocked = false, _paused = false;
  bool _intake = false, _response = false;
  String _status = 'replied';
  final _note = TextEditingController();
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _intake = widget.item.pauseIntake;
    _response = widget.item.pauseResponse;
    _note.addListener(_changed);
    _load();
  }

  void _changed() {
    if (mounted) setState(() => {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _generation++;
    _note.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    } else {
      _generation++;
      setState(() {
        _paused = true;
        _data = null;
      });
    }
  }

  Future<void> _load() async {
    final gen = ++_generation;
    setState(() {
      _loading = true;
      _data = null;
      _error = null;
      _paused = false;
    });
    try {
      if (widget.kind == AdminModule.pharmacies || widget.kind == AdminModule.history) {
        await widget.repository.dashboard();
        if (!mounted || gen != _generation) return;
        _data = widget.item.data;
      } else {
        final data = await widget.repository.detail(widget.kind, widget.item.id);
        if (!mounted || gen != _generation) return;
        _data = data;
        if (widget.kind == AdminModule.support) _note.text = data['reply'] as String? ?? '';
      }
    } on OperationsException catch (e) {
      if (!mounted || gen != _generation) return;
      _error = e.message;
      _blocked = e.denied || e.conflict;
    } catch (_) {
      if (!mounted || gen != _generation) return;
      _error = '상세 정보를 불러오지 못했어요.';
    }
    if (mounted && gen == _generation) setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (_busy || _blocked || _note.text.trim().length < 5) return;
    setState(() => _busy = true);
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('변경 내용을 저장할까요?'),
        content: Text(
          widget.kind == AdminModule.pharmacies
              ? '신규 접수 ${_intake ? '중지' : '허용'} · 응답 ${_response ? '제한' : '허용'} 상태를 적용하고 이력을 남깁니다.'
              : widget.kind == AdminModule.inquiries
              ? '이 문의를 취소합니다. 약국의 보유·조제 가능 여부를 대신 판단하지 않습니다.'
              : '고객에게 답변과 처리 상태가 표시됩니다.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('돌아가기')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('저장')),
        ],
      ),
    );
    if (!mounted) return;
    if (accepted != true) {
      setState(() => _busy = false);
      return;
    }
    try {
      switch (widget.kind) {
        case AdminModule.inquiries:
          await widget.repository.cancelInquiry(widget.item.id, _note.text);
        case AdminModule.pharmacies:
          await widget.repository.setPharmacy(widget.item, _intake, _response, _note.text);
        case AdminModule.support:
          final current = OperationItem(
            id: widget.item.id,
            title: widget.item.title,
            subtitle: widget.item.subtitle,
            status: widget.item.status,
            data: _data!,
          );
          await widget.repository.replySupport(current, _note.text, _status);
        case AdminModule.history:
          return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('처리 결과를 저장했어요.')));
        Navigator.pop(context);
      }
    } on OperationsException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _blocked = e.denied || e.conflict;
          if (e.denied) _data = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = '처리하지 못했어요. 연결을 확인해 주세요.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: Text(moduleTitle(widget.kind))),
    body: SafeArea(
      child: AdaptiveBody(
        child: _paused
            ? const Center(child: Text('관리자 권한을 확인하고 있어요.'))
            : ListView(
                padding: const EdgeInsets.symmetric(vertical: 24),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                children: [
                  Text(widget.item.title, style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 12),
                  Text(widget.item.subtitle),
                  const SizedBox(height: 24),
                  if (_loading) const Center(child: CircularProgressIndicator()),
                  if (_error != null)
                    AdminReviewCard(
                      child: Column(
                        children: [
                          Text(_error!),
                          OutlinedButton(
                            onPressed: _blocked ? () => Navigator.pop(context) : _load,
                            child: Text(_blocked ? '목록에서 다시 확인' : '다시 시도'),
                          ),
                        ],
                      ),
                    ),
                  if (_data != null && !_blocked) ...[
                    AdminReviewCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            operationStatus(_data!['status'] as String? ?? widget.item.status),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 16),
                          if (widget.kind == AdminModule.inquiries) ...[
                            for (final med in _data!['medicine_items'] as List)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Text((med as Map)['displayName'] as String),
                              ),
                            Text('응답 기한: ${_when(_data!['expires_at'])}'),
                            if ((_data!['response_items'] as List).isNotEmpty)
                              for (final med in _data!['response_items'] as List)
                                Text('${(med as Map)['displayName']} · ${med['status']}'),
                          ],
                          if (widget.kind == AdminModule.support) ...[
                            Text(_data!['body'] as String? ?? ''),
                            if (_data!['reply'] != null) ...[
                              const SizedBox(height: 20),
                              const Text('최근 답변'),
                              Text(_data!['reply'] as String),
                            ],
                          ],
                          if (widget.kind == AdminModule.pharmacies) ...[
                            Text(_data!['phone'] as String? ?? '공개 전화번호 없음'),
                            if (_data!['reason'] != null) ...[
                              const SizedBox(height: 12),
                              Text('최근 사유: ${_data!['reason']}'),
                            ],
                          ],
                          if (widget.kind == AdminModule.history) ...[
                            Text(_when(_data!['created_at'])),
                            Text(_data!['reason'] as String? ?? '열람 기록'),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (widget.kind == AdminModule.pharmacies) ...[
                      SwitchListTile(
                        value: _intake,
                        onChanged: _busy ? null : (v) => setState(() => _intake = v),
                        title: const Text('신규 문의 접수 중지'),
                        subtitle: const Text('기존 문의는 자동 취소하지 않습니다.'),
                      ),
                      SwitchListTile(
                        value: _response,
                        onChanged: _busy ? null : (v) => setState(() => _response = v),
                        title: const Text('약국 응답 제한'),
                        subtitle: const Text('새 수신 확인·응답 저장을 차단합니다.'),
                      ),
                    ],
                    if (widget.kind == AdminModule.support)
                      DropdownButtonFormField<String>(
                        initialValue: _status,
                        items: const [
                          DropdownMenuItem(value: 'in_progress', child: Text('확인 중')),
                          DropdownMenuItem(value: 'replied', child: Text('답변 완료')),
                          DropdownMenuItem(value: 'closed', child: Text('처리 완료')),
                        ],
                        onChanged: _busy ? null : (v) => setState(() => _status = v!),
                      ),
                    if (widget.kind != AdminModule.history &&
                        !(widget.kind == AdminModule.inquiries &&
                            !['queued', 'received'].contains(_data!['status']))) ...[
                      const SizedBox(height: 20),
                      TextField(
                        key: const Key('operation-note'),
                        controller: _note,
                        enabled: !_busy,
                        maxLength: widget.kind == AdminModule.support ? 2000 : 500,
                        minLines: 3,
                        maxLines: 8,
                        decoration: InputDecoration(
                          labelText: widget.kind == AdminModule.support ? '고객에게 보낼 답변' : '처리 사유',
                          hintText: '5자 이상 입력해 주세요. 개인정보·약사 자격 판단을 대신하는 내용을 적지 마세요.',
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        key: const Key('operation-save'),
                        onPressed: _busy || _note.text.trim().length < 5 ? null : _save,
                        child: Text(widget.kind == AdminModule.inquiries ? '문제 문의 취소' : '변경 저장'),
                      ),
                    ],
                  ],
                  const SizedBox(height: 32),
                ],
              ),
      ),
    ),
  );
}

String _when(dynamic value) {
  final time = DateTime.tryParse(value as String? ?? '');
  return time == null ? '시간 정보 없음' : DateFormat('yyyy.MM.dd HH:mm').format(time.toLocal());
}
