import 'package:yakri_patient/ui/features/pharmacy/widgets/staff_inquiry_card.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';

class StaffWorkspaceScreen extends StatefulWidget {
  const StaffWorkspaceScreen({
    super.key,
    required this.repository,
    required this.onSignOut,
    required this.onPatientMode,
    this.onAccount,
    this.onSettings,
  });
  final StaffAccountRepository repository;
  final Future<void> Function() onSignOut;
  final VoidCallback onPatientMode;
  final Future<void> Function()? onAccount, onSettings;
  @override
  State<StaffWorkspaceScreen> createState() => _StaffWorkspaceScreenState();
}

class _StaffWorkspaceScreenState extends State<StaffWorkspaceScreen> with WidgetsBindingObserver {
  Timer? _poll;
  bool _busy = false, _active = true, _authorized = false, _loading = true;
  int _generation = 0, _refreshId = 0;
  bool _refreshing = false;
  String _filter = 'waiting';
  String _roleLabel = '약국 담당자';
  List<String> _assignedNames = [];
  bool _projectOperator = false;
  String? _selected, _error, _notice;
  List<StaffPharmacy> _pharmacies = [];
  List<StaffInquiry> _inquiries = [];
  final Map<String, Map<int, String>> _drafts = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reload();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_active) _reload();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (_active) _reload();
  }

  @override
  void dispose() {
    _generation++;
    _poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant StaffWorkspaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _generation++;
      _refreshId++;
      _refreshing = false;
      _authorized = false;
      _loading = true;
      _busy = false;
      _pharmacies = [];
      _inquiries = [];
      _drafts.clear();
      _selected = null;
      _reload();
    }
  }

  void _denyAccess(String message) {
    _generation++;
    _refreshId++;
    _refreshing = false;
    setState(() {
      _authorized = false;
      _loading = false;
      _busy = false;
      _pharmacies = [];
      _inquiries = [];
      _selected = null;
      _drafts.clear();
      _notice = null;
      _error = message;
    });
  }

  Future<void> _reload() async {
    if (_busy || _refreshing || !mounted) return;
    setState(() => _refreshing = true);
    final version = _generation;
    final request = ++_refreshId;
    try {
      final account = await widget.repository.accountContext().timeout(const Duration(seconds: 6));
      if (!mounted || (version != _generation || request != _refreshId)) return;
      if (!account.canRespond) {
        _denyAccess('담당자 로그인과 업무 승인이 필요해요.');
        return;
      }
      final pharmacies = await widget.repository.pharmacies().timeout(const Duration(seconds: 6));
      if (!mounted || (version != _generation || request != _refreshId)) return;
      final selected = pharmacies.any((p) => p.id == _selected)
          ? _selected
          : (pharmacies.isEmpty ? null : pharmacies.first.id);
      final inquiries = selected == null
          ? <StaffInquiry>[]
          : await widget.repository.inquiries(selected).timeout(const Duration(seconds: 6));
      if (mounted && version == _generation && request == _refreshId) {
        setState(() {
          _roleLabel = account.roleLabel;
          _assignedNames = account.pharmacyNames;
          _projectOperator = account.accountRole == 'project_operator';
          _authorized = true;
          _loading = false;
          _pharmacies = pharmacies;
          _selected = selected;
          _inquiries = inquiries;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted && version == _generation && request == _refreshId) {
        if (error is StaffWorkspaceAccessException) {
          _denyAccess(error.message);
        } else {
          // A transport failure is not evidence that approval was revoked.
          setState(() {
            _loading = false;
            _error = '문의 갱신에 연결하지 못했어요. 기존 목록을 유지했어요. 다시 시도해 주세요.';
          });
        }
      }
    } finally {
      if (mounted && version == _generation && request == _refreshId) {
        setState(() => _refreshing = false);
      }
    }
  }

  Future<void> _action(Future<void> Function() action, {String message = '응답을 저장했어요.'}) async {
    if (_busy || !_authorized) return;
    // Do not let an older poll overwrite a response or pharmacy selection.
    _refreshId++;
    _refreshing = false;
    setState(() {
      _busy = true;
      _error = null;
    });
    final version = _generation;
    var succeeded = false, checked = false;
    try {
      final account = await widget.repository.accountContext().timeout(const Duration(seconds: 6));
      if (!mounted || version != _generation) return;
      if (!account.canRespond) {
        _denyAccess('담당자 업무 권한이 변경됐어요. 다시 확인해 주세요.');
        return;
      }
      checked = true;
      await action().timeout(const Duration(seconds: 15));
      if (!mounted || version != _generation) return;
      succeeded = true;
      setState(() => _notice = message);
    } catch (error) {
      if (mounted && version == _generation) {
        if (error is StaffWorkspaceAccessException) {
          _denyAccess(error.message);
        } else if (!checked) {
          setState(() => _error = '권한 확인에 연결하지 못해 작업을 보내지 않았어요. 다시 시도해 주세요.');
        } else {
          setState(
            () => _error = error is TimeoutException
                ? '처리 결과 확인 시간이 초과됐어요. 목록을 갱신해 결과를 확인해 주세요.'
                : error is InquiryRepositoryException
                ? error.message
                : '응답을 저장하지 못했어요. 취소·만료 상태를 확인해 주세요.',
          );
        }
      }
    } finally {
      if (mounted && version == _generation) setState(() => _busy = false);
    }
    if (mounted && version == _generation && succeeded) await _reload();
  }

  Future<void> _signOut() async {
    _denyAccess('로그아웃 중이에요.');
    try {
      await widget.onSignOut();
    } catch (_) {
      if (mounted) setState(() => _error = '로그아웃하지 못했어요. 연결을 확인하고 다시 시도해 주세요.');
    }
  }

  bool _needsResponse(StaffInquiry inquiry) {
    final phase = inquiry.record.phaseAt(DateTime.now());
    return phase == DemoInquiryPhase.waitingReceipt || phase == DemoInquiryPhase.waitingResponse;
  }

  @override
  Widget build(BuildContext context) {
    final visible =
        _inquiries
            .where(
              (i) =>
                  _filter == 'all' ||
                  (_filter == 'waiting' ? _needsResponse(i) : i.record.status == 'responded'),
            )
            .toList()
          ..sort((a, b) {
            if (_needsResponse(a) != _needsResponse(b)) return _needsResponse(a) ? -1 : 1;
            return a.record.expiresAt.compareTo(b.record.expiresAt);
          });
    final waiting = _inquiries.where(_needsResponse).length;
    final completed = _inquiries.where((i) => i.record.status == 'responded').length;
    final selectedNames = _pharmacies.where((p) => p.id == _selected).map((p) => p.name).toList();
    final name = selectedNames.isNotEmpty
        ? selectedNames.first
        : _assignedNames.isNotEmpty
        ? _assignedNames.first
        : '문의 수신 업무';
    return Scaffold(
      appBar: YakriAppBar(
        context: context,
        title: Text(_authorized ? '약국 문의함' : '담당자 권한 확인'),
        actions: [
          IconButton(
            tooltip: '문의함 새로고침',
            onPressed: _busy ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            tooltip: '업무 메뉴',
            onSelected: (v) {
              switch (v) {
                case 'account':
                  widget.onAccount?.call();
                case 'settings':
                  widget.onSettings?.call();
                case 'patient':
                  widget.onPatientMode();
                case 'logout':
                  _signOut();
              }
            },
            itemBuilder: (_) => [
              if (widget.onAccount != null)
                const PopupMenuItem(value: 'account', child: Text('내 계정·업무 권한')),
              if (widget.onSettings != null)
                const PopupMenuItem(value: 'settings', child: Text('설정')),
              const PopupMenuItem(value: 'patient', child: Text('일반 사용자 화면')),
              const PopupMenuItem(value: 'logout', child: Text('로그아웃')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: AdaptiveBody(
          child: RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 24),
              children: [
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (!_authorized)
                  _panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lock_outline, color: context.palette.accent, size: 36),
                        const SizedBox(height: 16),
                        Text(
                          _error?.contains('갱신에 연결') == true ? '문의함에 연결하지 못했어요' : '담당자 업무 권한이 필요해요',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 10),
                        const Text('계정 승인과 연결 상태를 다시 확인해 주세요.'),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: _busy ? null : _reload,
                          child: const Text('승인 상태 다시 확인'),
                        ),
                      ],
                    ),
                  ),
                if (_authorized) ...[
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: context.palette.band,
                      borderRadius: YakriRadius.xlAll,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.local_pharmacy_outlined,
                              color: context.palette.onBand,
                              size: 32,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _roleLabel,
                                style: TextStyle(color: context.palette.onBandMuted),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          name,
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: context.palette.onBand,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '도착한 문의를 확인하고\n약품별 상태를 전달해 주세요.',
                          style: TextStyle(color: context.palette.onBandMuted, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _metric('응답 필요', waiting)),
                      const SizedBox(width: 12),
                      Expanded(child: _metric('응답 완료', completed)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(
                        (_busy || _refreshing) ? Icons.sync : Icons.check_circle_outline,
                        color: context.palette.accent,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _busy
                              ? '요청 처리 중…'
                              : _refreshing
                              ? '새 문의 확인 중 · 화면을 계속 사용할 수 있어요'
                              : '자동 확인 중 · 5초마다 갱신',
                          style: TextStyle(color: context.palette.textSecondary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (_pharmacies.isNotEmpty) ...[
                    _panel(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey(_selected),
                        initialValue: _selected,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: '업무 약국'),
                        items: [
                          for (final p in _pharmacies)
                            DropdownMenuItem(
                              value: p.id,
                              child: Text(
                                '${p.name} · 대기 ${p.pendingCount}건',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _busy
                            ? null
                            : (v) {
                                _generation++;
                                _refreshId++;
                                _refreshing = false;
                                setState(() {
                                  _selected = v;
                                  _inquiries = [];
                                  _drafts.clear();
                                });
                                _reload();
                              },
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  Text('문의 목록', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final filter in const {
                          'waiting': '응답 필요',
                          'all': '전체',
                          'responded': '응답 완료',
                        }.entries)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(filter.value),
                              selected: _filter == filter.key,
                              onSelected: (_) => setState(() => _filter = filter.key),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_notice != null) ...[
                    _panel(
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline, color: context.palette.success),
                          const SizedBox(width: 12),
                          Expanded(child: Text(_notice!, semanticsLabel: _notice)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (visible.isEmpty)
                    _panel(
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: context.palette.mintSoft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.inbox_outlined,
                              color: context.palette.accent,
                              size: 40,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            _inquiries.isEmpty
                                ? '아직 도착한 문의가 없어요'
                                : _filter == 'waiting'
                                ? '응답이 필요한 문의가 없어요'
                                : '해당 상태의 문의가 없어요',
                            style: Theme.of(context).textTheme.titleLarge,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _inquiries.isEmpty
                                ? '사용자가 약품과 약국을 선택해 문의를 보내면\n이곳에서 확인할 수 있어요.'
                                : '다른 필터에서 문의 내역을 확인해 주세요.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: context.palette.textSecondary, height: 1.6),
                          ),
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: _busy ? null : _reload,
                            child: const Text('문의함 새로고침'),
                          ),
                        ],
                      ),
                    ),
                  for (final inquiry in visible)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: StaffInquiryCard(
                        inquiry: inquiry,
                        drafts: _drafts[inquiry.record.id] ?? const {},
                        busy: _busy,
                        onSelect: (index, status) => setState(
                          () => _drafts.putIfAbsent(inquiry.record.id, () => {})[index] = status,
                        ),
                        onReceive: () => _action(
                          () => widget.repository.receive(inquiry.record.id),
                          message: '문의 수신을 확인했어요.',
                        ),
                        onSend: () => _action(
                          () => widget.repository.respond(inquiry.record.id, [
                            for (var i = 0; i < inquiry.medicineNames.length; i++)
                              _drafts[inquiry.record.id]![i]!,
                          ]),
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  _panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('문의 응답 안내', style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 10),
                        Text(
                          _projectOperator
                              ? '프로젝트 운영 담당자의 수동 응답입니다.'
                              : '약국이 직접 확인한 시점의 정보로 응답해 주세요.',
                          style: TextStyle(color: context.palette.textSecondary, height: 1.5),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '실제 방문·조제 가능 여부는 현장에서 다시 확인해 주세요.',
                          style: TextStyle(color: context.palette.textSecondary, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  _panel(
                    child: Text(
                      _error!,
                      style: TextStyle(color: context.palette.danger, height: 1.5),
                    ),
                  ),
                ],
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel({required Widget child}) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: context.palette.surface,
      borderRadius: YakriRadius.lgAll,
      border: Border.all(color: context.palette.border),
    ),
    child: child,
  );
  Widget _metric(String label, int count) => _panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: context.palette.textSecondary)),
        const SizedBox(height: 8),
        Text(
          '$count건',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: context.palette.accent, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}
