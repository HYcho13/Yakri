import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/feedback/views/response_feedback_screen.dart';
import 'package:yakri_patient/ui/features/search/view_models/live_inquiry_view_model.dart';
import 'package:yakri_patient/ui/features/search/views/visit_flow_screen.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

class LiveInquiryScreen extends StatefulWidget {
  const LiveInquiryScreen({
    required this.draft,
    required this.repository,
    super.key,
  });

  final InquiryDraft draft;
  final InquiryRepository repository;

  @override
  State<LiveInquiryScreen> createState() => _LiveInquiryScreenState();
}

class _LiveInquiryScreenState extends State<LiveInquiryScreen> {
  late final LiveInquiryViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = LiveInquiryViewModel(
      repository: widget.repository,
      draft: widget.draft,
    )..addListener(_refresh);
    _viewModel.start();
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

  Future<void> _confirmCancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('문의를 취소할까요?'),
        content: const Text('약국이 이미 확인 중일 수 있으며, 취소한 문의는 다시 열 수 없어요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('계속 기다리기'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('문의 취소'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _viewModel.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: YakriAppBar(context: context, title: const Text('약국 문의')),
      body: SafeArea(
        child: AdaptiveBody(
          child: Column(
            children: [
              if (_viewModel.isOffline)
                const _StatusBanner(
                  icon: LucideIcons.wifiOff,
                  message: '오프라인입니다. 연결되면 최신 응답을 자동으로 다시 확인해요.',
                ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  child: switch (_viewModel.stage) {
                    LiveInquiryStage.creating => const _CreatingState(),
                    LiveInquiryStage.waiting => _WaitingState(
                      viewModel: _viewModel,
                      medicines: widget.draft.medicineItems,
                      onCancel: _confirmCancel,
                    ),
                    LiveInquiryStage.results => _ResultState(
                      viewModel: _viewModel,
                      followupRepository: widget.repository is PatientFollowupRepository
                          ? widget.repository as PatientFollowupRepository
                          : null,
                      onNewInquiry: () => Navigator.of(context).pop(),
                    ),
                    LiveInquiryStage.failed => _FailureState(
                      message: _viewModel.errorMessage ?? '문의를 처리하지 못했어요.',
                      onRetry: _viewModel.retry,
                    ),
                    LiveInquiryStage.cancelled => const _CancelledState(),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreatingState extends StatelessWidget {
  const _CreatingState();

  @override
  Widget build(BuildContext context) => Center(
    key: const Key('live-inquiry-creating'),
    child: Semantics(
      liveRegion: true,
      label: '주변 참여 약국에 문의를 보내는 중',
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 20),
          Text('주변 참여 약국에 문의하고 있어요'),
        ],
      ),
    ),
  );
}

class _WaitingState extends StatelessWidget {
  const _WaitingState({
    required this.viewModel,
    required this.medicines,
    required this.onCancel,
  });

  final LiveInquiryViewModel viewModel;
  final List<InquiryMedicineItem> medicines;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final record = viewModel.record!;
    return ListView(
      key: const Key('live-inquiry-waiting'),
      padding: const EdgeInsets.symmetric(vertical: 24),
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
          '주변 참여 약국 ${record.targetCount}곳에\n문의했어요',
          style: TextStyle(
            color: context.palette.textPrimary,
            fontSize: 30,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '${medicines.length}개 약품 · 반경 ${record.radiusMeters ~/ 1000}km',
          style: TextStyle(color: context.palette.textSecondary),
        ),
        const SizedBox(height: 24),
        _CountdownCard(
          remaining: viewModel.remaining,
          responseCount: viewModel.validResponses.length,
        ),
        const SizedBox(height: 16),
        const _StatusBanner(
          icon: LucideIcons.shieldCheck,
          message: '응답은 약국이 직접 입력하며, 정확한 위치와 처방전 원본은 전달되지 않습니다.',
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          key: const Key('refresh-live-inquiry-button'),
          onPressed: viewModel.isRefreshing ? null : viewModel.refresh,
          icon: const Icon(LucideIcons.refreshCw),
          label: Text(viewModel.isRefreshing ? '확인 중…' : '최신 상태 다시 확인'),
        ),
        TextButton(onPressed: onCancel, child: const Text('문의 취소')),
      ],
    );
  }
}

class _ResultState extends StatelessWidget {
  const _ResultState({
    required this.viewModel,
    required this.onNewInquiry,
    required this.followupRepository,
  });

  final LiveInquiryViewModel viewModel;
  final VoidCallback onNewInquiry;
  final PatientFollowupRepository? followupRepository;

  @override
  Widget build(BuildContext context) {
    final valid = viewModel.validResponses;
    final expired = viewModel.expiredResponses;
    return RefreshIndicator(
      onRefresh: viewModel.refresh,
      child: ListView(
        key: const Key('live-inquiry-results'),
        padding: const EdgeInsets.symmetric(vertical: 24),
        children: [
          Text(
            'PHARMACY RESPONSES',
            style: TextStyle(
              color: context.palette.success,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            valid.isNotEmpty
                ? '${valid.length}곳의 유효한 응답을\n가까운 순서로 보여드려요'
                : expired.isNotEmpty
                ? '확인된 응답이\n모두 만료됐어요'
                : '아직 확인된\n응답이 없어요',
            style: TextStyle(
              color: context.palette.textPrimary,
              fontSize: 28,
              height: 1.22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 20),
          for (var index = 0; index < valid.length; index++) ...[
            _ResponseCard(
              rank: index + 1,
              response: valid[index],
              onTap: () => Navigator.of(context).push(
                YakriRoute<void>(
                  builder: (_) => PharmacyDetailScreen(
                    response: valid[index],
                    followupRepository: followupRepository,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (valid.isEmpty && expired.isEmpty) ...[
            const _StatusBanner(
              icon: LucideIcons.hourglass,
              message: '이 범위에서는 응답한 약국이 없습니다. 반경을 바꿔 같은 약으로 다시 문의할 수 있어요.',
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('zero-response-new-inquiry'),
              onPressed: onNewInquiry,
              child: const Text('문의 반경 바꾸기'),
            ),
          ],
          if (expired.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('재확인이 필요한 응답 ${expired.length}건', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '응답 유효시간이 지나 현재 상태와 다를 수 있어요. 방문 전 전화로 다시 확인해 주세요.',
              style: TextStyle(color: context.palette.textSecondary),
            ),
            const SizedBox(height: 12),
            for (var index = 0; index < expired.length; index++) ...[
              _ExpiredResponseCard(
                response: expired[index],
                followupRepository: followupRepository,
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton(
              key: const Key('expired-response-new-inquiry'),
              onPressed: onNewInquiry,
              child: const Text('같은 약으로 다시 문의하기'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExpiredResponseCard extends StatelessWidget {
  const _ExpiredResponseCard({
    required this.response,
    required this.followupRepository,
  });

  final PharmacyInquiryResponse response;
  final PatientFollowupRepository? followupRepository;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(LucideIcons.clock),
      title: Text(response.pharmacy.displayName),
      subtitle: Text('${_distanceLabel(response.pharmacy.distanceMeters)} · 응답 만료 · 전화 재확인 필요'),
      trailing: const Icon(LucideIcons.chevronRight),
      onTap: () => Navigator.of(context).push(
        YakriRoute<void>(
          builder: (_) => PharmacyDetailScreen(
            response: response,
            followupRepository: followupRepository,
          ),
        ),
      ),
    ),
  );
}

class _ResponseCard extends StatelessWidget {
  const _ResponseCard({
    required this.rank,
    required this.response,
    required this.onTap,
  });

  final int rank;
  final PharmacyInquiryResponse response;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(YakriRadius.lg),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: context.palette.fillStrong,
              foregroundColor: context.palette.onFillStrong,
              child: Text('$rank'),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    response.pharmacy.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_distanceLabel(response.pharmacy.distanceMeters)} · 약국 직접 응답',
                    style: TextStyle(color: context.palette.textSecondary),
                  ),
                ],
              ),
            ),
            const Icon(LucideIcons.chevronRight),
          ],
        ),
      ),
    ),
  );
}

class PharmacyDetailScreen extends StatelessWidget {
  const PharmacyDetailScreen({
    required this.response,
    super.key,
    this.followupRepository,
  });

  final PharmacyInquiryResponse response;
  final PatientFollowupRepository? followupRepository;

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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: const Text('약국 상세')),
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
            const SizedBox(height: 8),
            Text(
              '${_distanceLabel(response.pharmacy.distanceMeters)} · 약국 직접 응답',
              style: TextStyle(color: context.palette.textSecondary),
            ),
            const SizedBox(height: 20),
            _StatusBanner(
              icon: LucideIcons.clock,
              message:
                  '응답 시각 ${_timeLabel(response.respondedAt)} · ${_timeLabel(response.expiresAt)}까지 유효',
            ),
            const SizedBox(height: 20),
            Text('약품별 확인', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            for (final item in response.items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(LucideIcons.pill),
                title: Text(_itemStatusLabel(item.status)),
                subtitle: item.consultationCandidateDisplayName == null
                    ? null
                    : Text('상담 참고 후보: ${item.consultationCandidateDisplayName}'),
              ),
            const Divider(height: 32),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.mapPin),
              title: Text(response.pharmacy.address),
              subtitle: const Text('공공데이터 주소'),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('prepare-pharmacy-visit'),
              onPressed: () => Navigator.of(context).push(
                YakriRoute<void>(
                  builder: (_) => VisitConfirmationScreen(
                    response: response,
                    repository: followupRepository,
                  ),
                ),
              ),
              icon: const Icon(LucideIcons.footprints),
              label: const Text('이 약국 방문 준비하기'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _navigate,
                    icon: const Icon(LucideIcons.navigation),
                    label: const Text('길찾기'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: response.pharmacy.phoneNumber == null ? null : _call,
                    icon: const Icon(LucideIcons.phone),
                    label: const Text('전화'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              key: const Key('report-response-button'),
              onPressed: () => Navigator.of(context).push(
                YakriRoute<void>(
                  builder: (_) => ResponseFeedbackScreen(
                    pharmacyName: response.pharmacy.displayName,
                    respondedAt: response.respondedAt,
                    onSubmit: followupRepository == null
                        ? null
                        : (reason, memo) => followupRepository!.submitResponseFeedback(
                            responseId: response.id,
                            reason: reason.name,
                            memo: memo,
                          ),
                  ),
                ),
              ),
              icon: const Icon(LucideIcons.flag),
              label: const Text('응답이 실제와 달랐어요'),
            ),
            const SizedBox(height: 18),
            Text(
              '약국 방문 시 원본 처방전을 지참해 주세요. 최종 조제와 대체조제 판단은 현장 약사에게 있습니다.',
              style: TextStyle(color: context.palette.textSecondary, height: 1.5),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CountdownCard extends StatelessWidget {
  const _CountdownCard({required this.remaining, required this.responseCount});

  final Duration remaining;
  final int responseCount;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: '남은 시간 ${_durationLabel(remaining)}, 유효 응답 $responseCount곳',
    child: Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: context.palette.band,
        borderRadius: BorderRadius.circular(YakriRadius.lg),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.hourglass, color: YakriColors.mint),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _durationLabel(remaining),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '유효 응답 $responseCount곳 · 실시간 확인 중',
                  style: TextStyle(color: context.palette.onBandMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _FailureState extends StatelessWidget {
  const _FailureState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    key: const Key('live-inquiry-failed'),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(LucideIcons.wifiOff, size: 48),
        const SizedBox(height: 16),
        const Text('문의를 보내지 못했어요'),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 20),
        FilledButton(onPressed: onRetry, child: const Text('다시 보내기')),
      ],
    ),
  );
}

class _CancelledState extends StatelessWidget {
  const _CancelledState();

  @override
  Widget build(BuildContext context) => Center(
    key: const Key('live-inquiry-cancelled'),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(LucideIcons.circleX, size: 48),
        const SizedBox(height: 16),
        const Text('문의가 취소됐어요'),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('돌아가기'),
        ),
      ],
    ),
  );
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: context.palette.roadIvory,
      borderRadius: BorderRadius.circular(YakriRadius.md),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: const TextStyle(height: 1.45))),
      ],
    ),
  );
}

String _durationLabel(Duration duration) {
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

String _distanceLabel(int meters) =>
    meters < 1000 ? '약 ${meters}m' : '약 ${(meters / 1000).toStringAsFixed(1)}km';

String _timeLabel(DateTime time) {
  final local = time.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _itemStatusLabel(InquiryItemResponseStatus status) => switch (status) {
  InquiryItemResponseStatus.available => '원처방약 확인됨',
  InquiryItemResponseStatus.consultationPossible => '약사 상담 가능한 후보 있음',
  InquiryItemResponseStatus.unavailable => '현재 확인되지 않음',
  InquiryItemResponseStatus.checking => '추가 확인 필요',
};
