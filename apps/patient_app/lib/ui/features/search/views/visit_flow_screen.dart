import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

class VisitConfirmationScreen extends StatelessWidget {
  const VisitConfirmationScreen({
    required this.response,
    super.key,
    this.repository,
  });

  final PharmacyInquiryResponse response;
  final PatientFollowupRepository? repository;

  Future<void> _call() async {
    final phone = response.pharmacy.phoneNumber;
    if (phone == null || phone.isEmpty) return;
    await launchUrl(Uri(scheme: 'tel', path: phone));
  }

  void _continue(BuildContext context) {
    Navigator.of(context).pushReplacement(
      YakriRoute<void>(
        builder: (_) => VisitPlanScreen(
          response: response,
          repository: repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    child: Scaffold(
      appBar: YakriAppBar(
        context: context,
        title: const Text('전화 재확인'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 28),
            children: [
              Text(
                response.pharmacy.displayName,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${_minutesAgo(response.respondedAt)}분 전 응답 · 마지막 확인 시각',
                style: TextStyle(color: context.palette.textSecondary),
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: context.palette.roadIvory,
                  borderRadius: BorderRadius.circular(YakriRadius.lg),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.phoneCall, size: 34),
                    SizedBox(height: 14),
                    Text(
                      '방문 전에 전화로 한 번 더 확인하세요.',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '응답 뒤에 재고나 조제 상황이 바뀌었을 수 있습니다.',
                      style: TextStyle(color: context.palette.textSecondary, height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              FilledButton.icon(
                key: const Key('visit-confirmation-call'),
                onPressed: YakriButtonHaptics.tap(
                  response.pharmacy.phoneNumber == null ? null : _call,
                ),
                icon: const Icon(LucideIcons.phone),
                label: const Text('전화로 확인하기'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                key: const Key('visit-confirmed-continue'),
                onPressed: YakriButtonHaptics.tap(() => _continue(context)),
                child: const Text('확인했어요, 방문 준비하기'),
              ),
              TextButton(
                key: const Key('visit-without-call'),
                onPressed: YakriButtonHaptics.tap(() => _continue(context)),
                child: const Text('전화 없이 진행'),
              ),
              TextButton(
                onPressed: YakriButtonHaptics.tap(() => Navigator.of(context).pop()),
                child: const Text('약국 상세로 돌아가기'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class VisitPlanScreen extends StatefulWidget {
  const VisitPlanScreen({
    required this.response,
    super.key,
    this.repository,
  });

  final PharmacyInquiryResponse response;
  final PatientFollowupRepository? repository;

  @override
  State<VisitPlanScreen> createState() => _VisitPlanScreenState();
}

class _VisitPlanScreenState extends State<VisitPlanScreen> {
  int _minutes = 20;
  bool _submitting = false;

  Future<void> _start() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await widget.repository?.planVisit(
        responseId: widget.response.id,
        afterMinutes: _minutes,
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        YakriRoute<void>(
          builder: (_) => VisitProgressScreen(
            response: widget.response,
            visitAfterMinutes: _minutes,
            repository: widget.repository,
          ),
        ),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('방문 준비를 저장하지 못했어요. 잠시 후 다시 시도해 주세요.')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: const Text('방문 준비')),
    body: SafeArea(
      child: AdaptiveBody(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            Text(
              '${widget.response.pharmacy.displayName}에\n언제 방문하세요?',
              style: TextStyle(
                color: context.palette.textPrimary,
                fontSize: 28,
                height: 1.25,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 22),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final minutes in const [10, 20, 30, 60])
                  ChoiceChip(
                    label: Text(minutes == 60 ? '1시간 후' : '$minutes분 후'),
                    selected: _minutes == minutes,
                    onSelected: YakriButtonHaptics.selection(
                      (_) => setState(() => _minutes = minutes),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            const _VisitNotice(
              icon: LucideIcons.shieldAlert,
              text: '연락처와 정확한 위치는 약국에 전달하지 않습니다. 로그인 상태에서는 방문 상태만 계정 기기 간 동기화됩니다.',
            ),
            const SizedBox(height: 12),
            const _VisitNotice(
              icon: LucideIcons.fileText,
              text: '원본 처방전을 꼭 가져가세요. 약국은 방문 전에 약을 미리 조제하지 않습니다.',
            ),
            const SizedBox(height: 28),
            FilledButton(
              key: const Key('start-visit-button'),
              onPressed: YakriButtonHaptics.tap(_submitting ? null : _start),
              child: Text(_submitting ? '저장 중…' : '방문 준비 시작하기'),
            ),
          ],
        ),
      ),
    ),
  );
}

class VisitProgressScreen extends StatefulWidget {
  const VisitProgressScreen({
    required this.response,
    required this.visitAfterMinutes,
    super.key,
    this.repository,
  });

  final PharmacyInquiryResponse response;
  final int visitAfterMinutes;
  final PatientFollowupRepository? repository;

  @override
  State<VisitProgressScreen> createState() => _VisitProgressScreenState();
}

class _VisitProgressScreenState extends State<VisitProgressScreen> {
  bool _submitting = false;

  PharmacyInquiryResponse get response => widget.response;
  int get visitAfterMinutes => widget.visitAfterMinutes;

  Future<void> _call() async {
    final phone = response.pharmacy.phoneNumber;
    if (phone == null || phone.isEmpty) return;
    await launchUrl(Uri(scheme: 'tel', path: phone));
  }

  Future<void> _navigate() async {
    final query = Uri.encodeComponent(response.pharmacy.address);
    final uri = switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => Uri.parse(
        'https://maps.apple.com/?q=$query',
      ),
      TargetPlatform.android => Uri.parse('geo:0,0?q=$query'),
      _ => Uri.parse('https://www.openstreetmap.org/search?query=$query'),
    };
    await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
  }

  Future<void> _finish(bool completed) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await widget.repository?.finishVisit(
        responseId: response.id,
        completed: completed,
      );
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('방문 상태를 저장하지 못했어요. 잠시 후 다시 시도해 주세요.')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: const Text('방문 진행')),
    body: SafeArea(
      child: AdaptiveBody(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            Text(
              response.pharmacy.displayName,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Row(
                  children: [
                    Text(
                      '$visitAfterMinutes',
                      style: const TextStyle(fontSize: 42, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('분 후 방문 예정\n진행 중')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: YakriButtonHaptics.tap(
                      response.pharmacy.phoneNumber == null ? null : _call,
                    ),
                    icon: const Icon(LucideIcons.phone),
                    label: const Text('전화'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: YakriButtonHaptics.tap(_navigate),
                    icon: const Icon(LucideIcons.navigation),
                    label: const Text('길찾기'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Text('약국에서는 이렇게 진행돼요', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            for (final step in const [
              ('01', '원본 처방전 제출'),
              ('02', '약사 확인'),
              ('03', '조제'),
              ('04', '약국에서 결제·수령'),
            ])
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text(step.$1)),
                title: Text(step.$2),
              ),
            const SizedBox(height: 22),
            FilledButton(
              key: const Key('complete-visit-button'),
              onPressed: YakriButtonHaptics.tap(_submitting ? null : () => _finish(true)),
              child: Text(_submitting ? '저장 중…' : '방문 완료'),
            ),
            TextButton(
              onPressed: YakriButtonHaptics.tap(_submitting ? null : () => _finish(false)),
              child: const Text('방문 취소'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _VisitNotice extends StatelessWidget {
  const _VisitNotice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: context.palette.roadIvory,
      borderRadius: BorderRadius.circular(YakriRadius.md),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(height: 1.45))),
      ],
    ),
  );
}

int _minutesAgo(DateTime value) => DateTime.now().difference(value).inMinutes.clamp(0, 999);
