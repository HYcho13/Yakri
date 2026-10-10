import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/operations_repository.dart';
import 'package:yakri_patient/domain/models/admin_operations.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/features/admin/widgets/admin_review_card.dart';
import 'package:yakri_patient/ui/features/admin/view_models/operations_list_view_model.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key, required this.repository});
  final OperationsRepository repository;
  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> with WidgetsBindingObserver {
  late final OperationsListViewModel _model;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _model = OperationsListViewModel(widget.repository, customer: true)..load();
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

  Future<void> _compose() async {
    await Navigator.of(
      context,
    ).push(YakriRoute<void>(builder: (_) => SupportComposeScreen(repository: widget.repository)));
    if (mounted) await _model.load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(
      context: context,
      title: const Text('고객 문의'),
      actions: [
        IconButton(tooltip: '문의 새로고침', onPressed: _model.load, icon: const Icon(Icons.refresh)),
      ],
    ),
    body: SafeArea(
      child: AdaptiveBody(
        child: ListenableBuilder(
          listenable: _model,
          builder: (context, _) => RefreshIndicator(
            onRefresh: _model.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 24),
              children: [
                Text('도움이 필요하신가요?', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 12),
                Text(
                  '계정·앱 이용·약국 문의 과정의 문제를 알려 주세요. 운영자의 답변을 이 화면에서 확인할 수 있어요.',
                  style: TextStyle(color: context.palette.textSecondary, height: 1.5),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _compose,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('새 고객 문의 작성'),
                ),
                const SizedBox(height: 24),
                if (_model.loading)
                  const Center(child: CircularProgressIndicator())
                else if (_model.error != null)
                  AdminReviewCard(
                    child: Column(
                      children: [
                        Text(_model.error!),
                        TextButton(onPressed: _model.load, child: const Text('다시 확인')),
                      ],
                    ),
                  )
                else if (_model.rows.isEmpty)
                  const AdminReviewCard(child: Text('접수한 고객 문의가 없어요.')),
                for (final item in _model.rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AdminReviewCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            operationStatus(item.status),
                            style: TextStyle(color: context.palette.accent),
                          ),
                          const SizedBox(height: 12),
                          Text(item.title, style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 8),
                          Text(item.data['body'] as String? ?? ''),
                          const SizedBox(height: 16),
                          const Divider(),
                          Text(
                            item.data['reply'] != null ? '운영자 답변' : '답변 대기',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(item.data['reply'] as String? ?? '확인 후 답변을 남겨 드릴게요.'),
                          if ((item.data['replies'] as List? ?? []).length > 1) ...[
                            const SizedBox(height: 16),
                            const Text('이전 답변 이력'),
                            for (final reply in (item.data['replies'] as List).take(
                              (item.data['replies'] as List).length - 1,
                            ))
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(
                                  '${operationStatus((reply as Map)['status'] as String)} · ${reply['body']}',
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class SupportComposeScreen extends StatefulWidget {
  const SupportComposeScreen({super.key, required this.repository});
  final OperationsRepository repository;
  @override
  State<SupportComposeScreen> createState() => _SupportComposeScreenState();
}

class _SupportComposeScreenState extends State<SupportComposeScreen> {
  final _subject = TextEditingController(), _body = TextEditingController();
  String _category = 'app';
  bool _consent = false, _busy = false;
  String? _error;
  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_consent || _subject.text.trim().length < 2 || _body.text.trim().length < 10) {
      setState(() => _error = '제목 2자·내용 10자 이상과 수집 동의를 확인해 주세요.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.createSupport(_category, _subject.text, _body.text, _consent);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('고객 문의를 접수했어요.')));
        Navigator.pop(context);
      }
    } on OperationsException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = '접수하지 못했어요. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: const Text('고객 문의 작성')),
    body: SafeArea(
      child: AdaptiveBody(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _category,
              items: const [
                DropdownMenuItem(value: 'account', child: Text('계정·로그인')),
                DropdownMenuItem(value: 'app', child: Text('앱 이용 오류')),
                DropdownMenuItem(value: 'pharmacy', child: Text('약국 문의')),
                DropdownMenuItem(value: 'other', child: Text('기타')),
              ],
              onChanged: _busy ? null : (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 20),
            TextField(
              key: const Key('support-subject'),
              controller: _subject,
              enabled: !_busy,
              maxLength: 120,
              decoration: const InputDecoration(labelText: '문의 제목'),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('support-body'),
              controller: _body,
              enabled: !_busy,
              maxLength: 2000,
              minLines: 5,
              maxLines: 10,
              decoration: const InputDecoration(
                labelText: '문의 내용',
                hintText: '어떤 화면에서 문제가 생겼는지 적어 주세요. 처방전 원본·주민등록번호·건강정보 등 불필요한 개인정보는 적지 마세요.',
              ),
            ),
            CheckboxListTile(
              key: const Key('support-consent'),
              contentPadding: EdgeInsets.zero,
              value: _consent,
              onChanged: _busy ? null : (v) => setState(() => _consent = v ?? false),
              title: const Text('고객지원 목적으로 문의 내용·처리 내역을 수집하는 데 동의합니다.'),
              subtitle: const Text('계정 유지 동안 보관하고 계정 삭제 시 함께 삭제합니다. 동의하지 않으면 접수할 수 없습니다.'),
            ),
            if (_error != null) Text(_error!, style: TextStyle(color: context.palette.danger)),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('support-submit'),
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? '접수 중…' : '고객 문의 접수'),
            ),
          ],
        ),
      ),
    ),
  );
}
