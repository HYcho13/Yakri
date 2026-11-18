import 'dart:async';

import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/ui/features/search/views/demo_inquiry_screen.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class InquiryHistoryScreen extends StatefulWidget {
  const InquiryHistoryScreen({required this.repository, super.key, this.onRepeat});

  final InquiryHistoryRepository repository;
  final ValueChanged<InquiryHistoryEntry>? onRepeat;

  @override
  State<InquiryHistoryScreen> createState() => _InquiryHistoryScreenState();
}

class _InquiryHistoryScreenState extends State<InquiryHistoryScreen> {
  late Future<List<InquiryHistoryEntry>> _history = widget.repository.fetchOwnInquiryHistory();

  Timer? _poll;
  bool _refreshing = false;
  bool _waiting = false;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (!_waiting ||
          _refreshing ||
          ModalRoute.of(context)?.isCurrent != true ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      _refreshing = true;
      final generation = _generation;
      try {
        final rows = await widget.repository.fetchOwnInquiryHistory();
        if (mounted && generation == _generation) {
          setState(() {
            _history = Future.value(rows);
          });
        }
      } catch (_) {
        // Retain visible history on background network failure.
      } finally {
        _refreshing = false;
      }
    });
  }

  @override
  void dispose() {
    _generation++;
    _poll?.cancel();
    super.dispose();
  }

  void _retry() {
    _generation++;
    final next = widget.repository.fetchOwnInquiryHistory();
    setState(() {
      _history = next;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(
      context: context,
      title: const Text('문의 기록'),
      actions: [
        IconButton(tooltip: '문의 기록 새로고침', onPressed: _retry, icon: const Icon(Icons.refresh)),
      ],
    ),
    body: SafeArea(
      child: AdaptiveBody(
        child: FutureBuilder<List<InquiryHistoryEntry>>(
          future: _history,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done && !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _HistoryState(
                icon: LucideIcons.cloudOff,
                title: '문의 기록을 불러오지 못했어요',
                description: '네트워크를 확인하고 다시 시도해 주세요.',
                action: FilledButton(
                  onPressed: YakriButtonHaptics.tap(_retry),
                  child: const Text('다시 시도'),
                ),
              );
            }
            final entries = snapshot.data ?? const [];
            _waiting = entries.any((entry) => entry.record.status == InquiryStatus.open);
            if (entries.isEmpty) {
              return const _HistoryState(
                icon: LucideIcons.history,
                title: '아직 문의 기록이 없어요',
                description: '약품을 확인하고 약국에 문의하면 여기에 표시됩니다.',
              );
            }
            return RefreshIndicator(
              onRefresh: () async {
                _retry();
                await _history;
              },
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 16),
                itemCount: entries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _HistoryCard(
                  entry: entries[index],
                  onOpen:
                      entries[index].demoInquiry == null ||
                          widget.repository is! DemoInquiryRepository
                      ? null
                      : () async {
                          final entry = entries[index];
                          await Navigator.of(context).push(
                            YakriRoute<void>(
                              builder: (_) => DemoInquiryScreen(
                                repository: widget.repository as DemoInquiryRepository,
                                initialRecord: entry.demoInquiry,
                                draft: InquiryDraft(
                                  medicineItems: entry.medicineItems,
                                  radiusMeters: entry.record.radiusMeters,
                                  location: const EphemeralLocation(latitude: 0, longitude: 0),
                                ),
                                pharmacies: const [],
                              ),
                            ),
                          );
                          if (mounted) _retry();
                        },
                  onRepeat: widget.onRepeat == null ? null : () => widget.onRepeat!(entries[index]),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.entry, this.onRepeat, this.onOpen});

  final InquiryHistoryEntry entry;
  final VoidCallback? onRepeat, onOpen;

  @override
  Widget build(BuildContext context) {
    final phase = entry.demoInquiry?.phaseAt(DateTime.now());
    final phaseLabel = switch (phase) {
      DemoInquiryPhase.waitingReceipt || DemoInquiryPhase.waitingResponse => '미응답',
      DemoInquiryPhase.expired => '미응답 · 문의 만료',
      DemoInquiryPhase.responseReady => '응답 도착',
      DemoInquiryPhase.responseStale => '응답 만료 · 재확인 필요',
      DemoInquiryPhase.responseUnverified => '유효정보 확인 필요',
      _ => null,
    };
    final status = switch (entry.record.status) {
      InquiryStatus.open => ('미응답', context.palette.textSecondary),
      InquiryStatus.completed => ('완료', context.palette.textPrimary),
      InquiryStatus.cancelled => ('취소됨', context.palette.textSecondary),
      InquiryStatus.expired => ('기간 종료', context.palette.textSecondary),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.medicineItems.isEmpty ? '약품 정보 없음' : entry.medicineItems.first.displayName,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  phaseLabel ?? status.$1,
                  style: TextStyle(color: status.$2, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            if (entry.medicineItems.length > 1) ...[
              const SizedBox(height: 5),
              Text('외 ${entry.medicineItems.length - 1}개 약품'),
            ],
            if (entry.pharmacyName != null) ...[
              const SizedBox(height: 8),
              Text(entry.pharmacyName!, style: TextStyle(color: context.palette.textSecondary)),
            ],
            const SizedBox(height: 12),
            Text(
              '${_date(entry.record.createdAt)} · 반경 ${entry.record.radiusMeters ~/ 1000}km · ${entry.record.targetCount}곳 전송',
              style: TextStyle(color: context.palette.textSecondary),
            ),
            const SizedBox(height: 10),
            Text(
              '만료된 약국 응답 내용은 기록에 보관하지 않습니다.',
              style: TextStyle(color: context.palette.textSecondary, fontSize: 12),
            ),
            if (onOpen != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.receipt_long),
                label: const Text('응답 상세 보기'),
              ),
            ],
            if (onRepeat != null && entry.medicineItems.isNotEmpty) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: YakriButtonHaptics.tap(onRepeat),
                icon: const Icon(LucideIcons.rotateCcw),
                label: const Text('같은 약으로 다시 문의'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _date(DateTime value) =>
      '${value.year}.${value.month.toString().padLeft(2, '0')}.${value.day.toString().padLeft(2, '0')}';
}

class _HistoryState extends StatelessWidget {
  const _HistoryState({
    required this.icon,
    required this.title,
    required this.description,
    this.action,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget? action;

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      const SizedBox(height: 100),
      Icon(icon, size: 54, color: context.palette.textSecondary),
      const SizedBox(height: 18),
      Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      Text(
        description,
        textAlign: TextAlign.center,
        style: TextStyle(color: context.palette.textSecondary, height: 1.5),
      ),
      if (action != null) ...[const SizedBox(height: 24), action!],
    ],
  );
}
