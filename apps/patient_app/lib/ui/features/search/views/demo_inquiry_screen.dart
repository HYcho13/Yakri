import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yakri_patient/ui/features/search/widgets/inquiry_waiting_actions.dart';
import 'package:yakri_patient/ui/features/search/widgets/inquiry_receipt_hero.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';

class DemoInquiryScreen extends StatefulWidget {
  const DemoInquiryScreen({
    super.key,
    required this.repository,
    required this.draft,
    required this.pharmacies,
    this.initialPharmacyId,
    this.projectPharmacy = false,
    this.onChooseAnotherPharmacy,
    this.openPhone = _openPhoneApp,
  });
  final DemoInquiryRepository repository;
  final InquiryDraft draft;
  final List<InquiryPharmacy> pharmacies;
  final String? initialPharmacyId;
  final bool projectPharmacy;
  final VoidCallback? onChooseAnotherPharmacy;
  final Future<bool> Function(Uri) openPhone;
  @override
  State<DemoInquiryScreen> createState() => _DemoInquiryScreenState();
}

class _DemoInquiryScreenState extends State<DemoInquiryScreen> with WidgetsBindingObserver {
  Timer? _poll;
  final _scrollController = ScrollController();
  bool _active = true;
  @override
  void initState() {
    super.initState();
    if (widget.pharmacies.any((p) => p.id == widget.initialPharmacyId)) {
      _selected = widget.initialPharmacyId;
    }
    WidgetsBinding.instance.addObserver(this);
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
      final record = _record;
      if (_active && record != null && record.status != 'cancelled') {
        _run(() => widget.repository.fetchDemo(record.id), silent: true);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    final record = _record;
    if (_active && record != null) _run(() => widget.repository.fetchDemo(record.id), silent: true);
  }

  @override
  void dispose() {
    _poll?.cancel();
    _scrollController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String? _selected;
  DemoInquiry? _record;
  bool _busy = false;
  String? _error;
  bool _openingPhone = false;

  Future<void> _callPharmacy(Uri uri) async {
    if (_openingPhone) return;
    _openingPhone = true;
    try {
      final opened = await widget.openPhone(uri);
      if (!opened && mounted) setState(() => _error = '전화 앱을 열지 못했어요. 표시된 번호로 직접 확인해 주세요.');
    } catch (_) {
      if (mounted) setState(() => _error = '전화 앱을 열지 못했어요. 표시된 번호로 직접 확인해 주세요.');
    } finally {
      _openingPhone = false;
    }
  }

  Future<void> _run(Future<DemoInquiry> Function() action, {bool silent = false}) async {
    if (_busy) return;
    _busy = true;
    if (!silent) {
      setState(() => _error = null);
    }
    try {
      final result = await action();
      if (mounted) {
        final firstReceipt = _record == null;
        setState(() {
          _record = result;
          _error = null;
        });
        if (firstReceipt) {
          unawaited(HapticFeedback.mediumImpact());
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _scrollController.hasClients) _scrollController.jumpTo(0);
          });
        }
      }
    } on InquiryRepositoryException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = '연결을 확인하고 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = _record;
    final now = DateTime.now();
    final phase = record?.phaseAt(now);
    final expired = phase == DemoInquiryPhase.expired;
    final target = widget.pharmacies.where((p) => p.id == _selected).firstOrNull;
    final number = target?.phoneNumber?.replaceAll(RegExp(r'[^0-9+]'), '');
    final phone = number != null && RegExp(r'^\+?[0-9]{8,15}$').hasMatch(number)
        ? Uri(scheme: 'tel', path: number)
        : null;
    final waited = record?.createdAt == null || record!.createdAt!.isAfter(now)
        ? null
        : now.difference(record.createdAt!).inMinutes;
    return Scaffold(
      appBar: YakriAppBar(context: context, title: const Text('약국 문의')),
      bottomNavigationBar: record == null
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  onPressed: _busy || _selected == null
                      ? null
                      : () => _run(() => widget.repository.sendDemo(widget.draft, _selected!)),
                  child: Text(_busy ? '저장 중…' : '문의 보내기'),
                ),
              ),
            )
          : null,
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: 24),
            children: [
              if (record == null) ...[
                Text(
                  _selected == null ? '문의할 약국을 선택해 주세요' : '문의 내용을 확인해 주세요',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text('약품 정보와 선택한 약국을 확인한 뒤 문의를 보내 주세요.'),
              ] else
                InquiryReceiptHero(
                  key: ValueKey('receipt-${record.id}'),
                  completed:
                      phase == DemoInquiryPhase.responseReady ||
                      phase == DemoInquiryPhase.waitingReceipt ||
                      phase == DemoInquiryPhase.waitingResponse,
                  title: switch (record.status) {
                    'cancelled' => '문의가 취소됐어요',
                    'responded' => '약국 응답을 확인해 주세요',
                    _ => expired ? '문의가 만료됐어요' : '문의가 접수됐어요',
                  },
                  subtitle: record.status == 'queued' && !expired
                      ? '문의 내용을 안전하게 저장했어요.\n담당자의 확인과 응답을 기다려 주세요.'
                      : '문의 진행 상태와 약품별 응답을 여기서 확인할 수 있어요.',
                ),
              const SizedBox(height: 24),
              if (record == null) ...[
                for (final item in widget.draft.medicineItems) Text(item.displayName),
                const SizedBox(height: 20),
                Text(widget.initialPharmacyId == null ? '주변 약국' : '선택한 약국'),
                for (final pharmacy in widget.pharmacies.where(
                  (p) => widget.initialPharmacyId == null || p.id == widget.initialPharmacyId,
                ))
                  ListTile(
                    selected: _selected == pharmacy.id,
                    leading: Icon(
                      _selected == pharmacy.id ? Icons.check_circle : Icons.circle_outlined,
                    ),
                    onTap: _busy ? null : () => setState(() => _selected = pharmacy.id),
                    title: Text(pharmacy.displayName),
                    subtitle: widget.projectPharmacy
                        ? const Text('연결된 약국 담당자에게 전송')
                        : Text('${pharmacy.address}\n약 ${pharmacy.distanceMeters}m'),
                  ),
              ] else ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.local_pharmacy_outlined),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                record.pharmacyName,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.pharmacies.where((p) => p.id == _selected).firstOrNull?.address ??
                              '',
                        ),
                        const Divider(height: 28),
                        Text('문의한 약품', style: Theme.of(context).textTheme.labelLarge),
                        const SizedBox(height: 8),
                        for (final item in widget.draft.medicineItems)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(item.displayName),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      expired
                          ? '문의가 만료됐어요'
                          : switch (record.status) {
                              'responded' => '담당자의 응답이 도착했어요',
                              'received' => '수신 확인 완료',
                              'cancelled' => '문의를 취소했어요',
                              _ => '문의 접수 완료 · 수신 확인 대기',
                            },
                      style: Theme.of(context).textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                if (record.responses.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  if (record.respondedAt != null)
                    Text('응답 시각: ${record.respondedAt!.toLocal().toString().split('.').first}'),
                  if (record.responseExpiresAt != null)
                    Text(
                      '유효 시각: ${record.responseExpiresAt!.toLocal().toString().split('.').first}',
                    ),
                  for (final item in record.responses)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.name),
                      subtitle: Text(
                        phase == DemoInquiryPhase.responseUnverified
                            ? '유효정보 확인 필요'
                            : phase == DemoInquiryPhase.responseStale
                            ? '응답 만료 · 재확인 필요'
                            : switch (item.status) {
                                'available' => '확인됨',
                                'unavailable' => '확인되지 않음',
                                _ => '추가 확인 필요',
                              },
                      ),
                    ),
                  const Text('프로젝트 운영 담당자의 수동 응답입니다. 방문 전 실제 약국에 확인해 주세요.'),
                ],
                const SizedBox(height: 12),
                InquiryWaitingActions(
                  phase: phase!,
                  pharmacyName: target?.displayName ?? record.pharmacyName,
                  phoneNumber: target?.phoneNumber,
                  waitedMinutes: waited,
                  onCall: phone == null ? null : () => _callPharmacy(phone),
                  onChooseAnother: Navigator.of(context).canPop()
                      ? () {
                          widget.onChooseAnotherPharmacy?.call();
                          Navigator.of(context).pop();
                        }
                      : null,
                ),
                const SizedBox(height: 12),
                const Text('접수 → 수신 확인 → 응답', textAlign: TextAlign.center),
                const SizedBox(height: 8),
                const Text('5초마다 자동으로 확인해요.', textAlign: TextAlign.center),
                ExpansionTile(
                  title: const Text('문의 상세 정보'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SelectableText('문의 번호\n${record.id}'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: _busy
                      ? null
                      : () => _run(() => widget.repository.fetchDemo(record.id)),
                  label: const Text('수신 상태 다시 확인'),
                ),
                if (record.status == 'queued' && !expired)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(() => widget.repository.cancelDemo(record.id)),
                    child: const Text('문의 취소'),
                  ),
                const SizedBox(height: 16),
                const Text(
                  '프로젝트 운영 담당자가 문의를 확인합니다.\n수신 확인은 재고·조제 가능 여부를 뜻하지 않아요.\n방문 전 실제 약국에 확인해 주세요.',
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, semanticsLabel: _error),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool> _openPhoneApp(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);
