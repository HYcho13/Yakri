import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/features/help/models/service_help.dart';

class ServiceHelpScreen extends StatefulWidget {
  const ServiceHelpScreen({super.key});

  @override
  State<ServiceHelpScreen> createState() => _ServiceHelpScreenState();
}

class _ServiceHelpScreenState extends State<ServiceHelpScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <ServiceHelpIntent>[];

  @override
  void dispose() {
    _input.clear();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _answer(ServiceHelpIntent intent) {
    _input.clear();
    setState(() {
      _messages.add(intent);
      if (_messages.length > 8) _messages.removeAt(0);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      // The answers are above the FAQ and composer. Keep the newest answer visible
      // without a delayed animation that competes with keyboard/layout changes.
      _scroll.jumpTo(0);
    });
  }

  void _submit() {
    if (_input.text.trim().isEmpty) return;
    final intent = classifyServiceHelp(_input.text);
    _input.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    _answer(intent);
  }

  @override
  Widget build(BuildContext context) {
    final english = context.l10n.localeName.startsWith('en');
    return Scaffold(
      appBar: YakriAppBar(
        context: context,
        title: Text(english ? 'Service help' : '서비스 이용 도움말'),
      ),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(top: 16, bottom: 28),
            children: [
              Text(
                english ? 'On-device service guide · Not a trained AI' : '기기 내 서비스 안내 · 학습형 AI 아님',
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: context.palette.accent),
              ),
              const SizedBox(height: 12),
              Text(
                english
                    ? 'Service instructions only. Ask a pharmacist or clinician about symptoms or dosing. Do not enter personal details or prescription text. Questions are matched on this device without being sent to a server.'
                    : '서비스 사용 안내만 제공합니다. 증상·복용량 상담은 약사·의료진에게 확인해 주세요. 개인정보·처방전 원문은 입력하지 마세요. 질문은 기기 안에서 분류하며 외부로 전송하지 않습니다.',
                style: TextStyle(color: context.palette.textSecondary, height: 1.6),
              ),
              const SizedBox(height: 20),
              if (_messages.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    english
                        ? 'Recent guidance: ${_messages.length} · Kept only on this screen'
                        : '최근 안내 ${_messages.length}개 · 이 화면에서만 유지',
                    key: const Key('service-help-count'),
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              if (_messages.isEmpty)
                Text(
                  english
                      ? 'Ask about using YakRi or choose a question below.'
                      : '사용 방법을 입력하거나 아래 질문을 선택해 주세요.',
                ),
              ..._messages.reversed.indexed.map(
                (entry) => Semantics(
                  liveRegion: entry.$1 == 0,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.palette.surface,
                      borderRadius: BorderRadius.circular(YakriRadius.lg),
                      border: Border.all(color: context.palette.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          english ? 'Service guidance' : '이용 안내',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          serviceHelpAnswer(entry.$2, english: english),
                          style: const TextStyle(height: 1.7),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_messages.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    key: const Key('service-help-clear'),
                    onPressed: () {
                      _input.clear();
                      setState(_messages.clear);
                    },
                    child: Text(english ? 'Clear conversation' : '대화 지우기'),
                  ),
                ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('service-help-input'),
                controller: _input,
                maxLength: 200,
                inputFormatters: [LengthLimitingTextInputFormatter(200)],
                autocorrect: false,
                enableSuggestions: false,
                enableIMEPersonalizedLearning: false,
                autofillHints: const [],
                textInputAction: TextInputAction.send,
                decoration: InputDecoration(
                  labelText: english ? 'Ask about using YakRi' : '서비스 사용 방법 질문',
                  hintText: english ? 'For example: how to import CSV' : '예: CSV 가져오는 방법',
                  helperText: english ? 'Original questions are not kept.' : '입력 원문은 대화에 남기지 않아요.',
                  helperMaxLines: 3,
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const Key('service-help-send'),
                onPressed: _submit,
                icon: const Icon(Icons.send_outlined),
                label: Text(english ? 'Show guidance' : '안내 확인'),
              ),
              const SizedBox(height: 24),
              Text(
                english ? 'Frequently asked questions' : '자주 묻는 질문',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              ...serviceHelpTopics.map(
                (topic) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OutlinedButton(
                    key: ValueKey('service-help-topic-${topic.intent.name}'),
                    onPressed: () => _answer(topic.intent),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      alignment: AlignmentDirectional.centerStart,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    child: Text(topic.question(english)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${english ? 'Content date' : '안내 기준'} $serviceHelpContentVersion',
                style: TextStyle(color: context.palette.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
