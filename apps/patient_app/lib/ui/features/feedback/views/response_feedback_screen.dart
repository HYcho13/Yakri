import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_content_switcher.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

enum ResponseFeedbackReason { unavailable, closed, other }

class ResponseFeedbackScreen extends StatefulWidget {
  const ResponseFeedbackScreen({
    required this.pharmacyName,
    required this.respondedAt,
    super.key,
    this.onSubmit,
  });

  final String pharmacyName;
  final DateTime respondedAt;
  final Future<void> Function(ResponseFeedbackReason reason, String? memo)? onSubmit;

  @override
  State<ResponseFeedbackScreen> createState() => _ResponseFeedbackScreenState();
}

class _ResponseFeedbackScreenState extends State<ResponseFeedbackScreen> {
  final _memoController = TextEditingController();
  ResponseFeedbackReason? _reason;
  bool _submitting = false;
  bool _complete = false;

  @override
  void dispose() {
    _memoController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null || _submitting) return;
    setState(() => _submitting = true);
    final memo = _memoController.text.trim();
    try {
      await widget.onSubmit?.call(reason, memo.isEmpty ? null : memo);
      if (mounted) setState(() => _complete = true);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('내용을 보내지 못했어요. 잠시 후 다시 시도해 주세요.')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: const Text('응답 신고·정정')),
    body: SafeArea(
      child: AdaptiveBody(
        child: YakriContentSwitcher(
          child: _complete
              ? _FeedbackComplete(onDone: () => Navigator.of(context).pop())
              : ListView(
                  key: const ValueKey('feedback-form'),
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  children: [
                    Text(
                      '응답이 실제와\n달랐나요?',
                      style: TextStyle(
                        color: context.palette.textPrimary,
                        fontSize: 30,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Card(
                      child: ListTile(
                        leading: const Icon(LucideIcons.cross),
                        title: Text(widget.pharmacyName),
                        subtitle: Text('${_time(widget.respondedAt)} 응답 · 약국 직접 응답'),
                      ),
                    ),
                    const SizedBox(height: 18),
                    for (final option in const [
                      (ResponseFeedbackReason.unavailable, '재고가 없었어요'),
                      (ResponseFeedbackReason.closed, '영업하지 않았어요'),
                      (ResponseFeedbackReason.other, '기타'),
                    ]) ...[
                      Card(
                        child: ListTile(
                          onTap: YakriButtonHaptics.tap(
                            _submitting ? null : () => setState(() => _reason = option.$1),
                          ),
                          leading: Icon(
                            _reason == option.$1 ? LucideIcons.circleDot : LucideIcons.circle,
                          ),
                          title: Text(option.$2),
                          selected: _reason == option.$1,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('response-feedback-memo'),
                      controller: _memoController,
                      enabled: !_submitting,
                      maxLength: 500,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: '메모 (선택)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '보내주신 내용은 응답 정확도 확인에만 쓰이며, 약국 순서나 노출에는 영향을 주지 않습니다.',
                      style: TextStyle(color: context.palette.textSecondary, height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      key: const Key('submit-response-feedback'),
                      onPressed: YakriButtonHaptics.tap(
                        _reason == null || _submitting ? null : _submit,
                      ),
                      child: Text(
                        _submitting
                            ? '보내는 중…'
                            : widget.onSubmit == null
                            ? '작성 화면 확인하기'
                            : '보내기',
                      ),
                    ),
                  ],
                ),
        ),
      ),
    ),
  );
}

class _FeedbackComplete extends StatelessWidget {
  const _FeedbackComplete({required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Center(
    key: const ValueKey('feedback-complete'),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(LucideIcons.circleCheck, color: context.palette.success, size: 56),
        const SizedBox(height: 18),
        Text('내용을 접수했어요', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          '보내주신 내용은 응답 정확도 확인에만 사용됩니다.',
          textAlign: TextAlign.center,
          style: TextStyle(color: context.palette.textSecondary),
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: YakriButtonHaptics.tap(onDone), child: const Text('완료')),
      ],
    ),
  );
}

String _time(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
