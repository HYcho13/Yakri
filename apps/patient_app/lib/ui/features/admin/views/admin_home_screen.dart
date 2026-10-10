import 'package:yakri_patient/data/repositories/operations_repository.dart';
import 'package:yakri_patient/domain/models/admin_operations.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_operations_screen.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/ui/features/settings/views/settings_screen.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({
    super.key,
    required this.email,
    required this.onOpenReview,
    required this.onAccount,
    required this.onSignOut,
    required this.onPatientMode,
    required this.authRepository,
    required this.agreementRepository,
    this.operationsRepository,
  });
  final String email;
  final OperationsRepository? operationsRepository;
  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final Future<void> Function() onOpenReview, onAccount, onSignOut;
  final VoidCallback onPatientMode;
  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> with WidgetsBindingObserver {
  bool _busy = false, _loading = true;
  AdminDashboard? _dashboard;
  String? _error;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _generation++;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
    } else {
      _generation++;
      setState(() => _dashboard = null);
    }
  }

  Future<void> _refresh() async {
    final gen = ++_generation;
    setState(() => _loading = true);
    if (widget.operationsRepository == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final value = await widget.operationsRepository!.dashboard();
      if (mounted && gen == _generation) {
        setState(() {
          _dashboard = value;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted && gen == _generation) {
        setState(() {
          _dashboard = null;
          _error = '운영 현황을 확인하지 못했어요.';
        });
      }
    }
    if (mounted && gen == _generation) setState(() => _loading = false);
  }

  Future<void> _review() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onOpenReview();
      if (mounted) await _refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('관리자 권한과 연결을 확인해 주세요.')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _module(AdminModule kind) async {
    if (widget.operationsRepository == null) return;
    await Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => AdminOperationsScreen(repository: widget.operationsRepository!, kind: kind),
      ),
    );
    if (mounted) await _refresh();
  }

  void _settings() {
    final navigator = Navigator.of(context);
    navigator.push(
      YakriRoute<void>(
        builder: (_) => SettingsScreen(
          authRepository: widget.authRepository,
          agreementRepository: widget.agreementRepository,
          onSwitchToPatient: () {
            navigator.pop();
            widget.onPatientMode();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(
      context: context,
      title: const Text('운영자 홈'),
      actions: [
        IconButton(tooltip: '설정', onPressed: _settings, icon: const Icon(Icons.settings_outlined)),
      ],
    ),
    body: SafeArea(
      child: AdaptiveBody(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 24),
            children: [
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
                          Icons.admin_panel_settings_outlined,
                          color: context.palette.onBand,
                          size: 32,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'YakRi 운영센터',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: context.palette.onBandMuted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '운영자 / 관리자',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(color: context.palette.onBand, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '서비스의 흐름을 확인하고\n필요한 조치를 관리하세요.',
                      style: TextStyle(color: context.palette.onBandMuted, height: 1.5),
                    ),
                    const SizedBox(height: 18),
                    Text(widget.email, style: TextStyle(color: context.palette.onBandMuted)),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(child: Text('현재 운영 현황', style: Theme.of(context).textTheme.titleLarge)),
                  if (_loading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    IconButton(
                      tooltip: '운영 현황 새로고침',
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _metric('가입 검토', _dashboard?.pendingRegistrations)),
                  const SizedBox(width: 12),
                  Expanded(child: _metric('응답 대기', _dashboard?.waitingInquiries)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _metric('운영 제한 약국', _dashboard?.pausedPharmacies)),
                  const SizedBox(width: 12),
                  Expanded(child: _metric('CS 처리 대기', _dashboard?.waitingSupport)),
                ],
              ),
              if (_error != null) TextButton(onPressed: _refresh, child: Text('$_error 다시 확인')),
              const SizedBox(height: 28),
              Text('주요 업무', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 14),
              _action(
                '약국 가입 검토 열기',
                '면허·본인·소속 자료 확인',
                Icons.fact_check_outlined,
                _busy ? null : _review,
              ),
              _action(
                '문의 관리',
                '진행 상태 확인 · 문제 문의 처리',
                Icons.inbox_outlined,
                widget.operationsRepository == null ? null : () => _module(AdminModule.inquiries),
              ),
              _action(
                '약국 관리',
                '접수 중지 · 응답 제한 · 운영 재개',
                Icons.local_pharmacy_outlined,
                widget.operationsRepository == null ? null : () => _module(AdminModule.pharmacies),
              ),
              _action(
                '고객 문의(CS)',
                '접수 내용 확인 · 답변 · 처리 완료',
                Icons.support_agent_outlined,
                widget.operationsRepository == null ? null : () => _module(AdminModule.support),
              ),
              _action(
                '운영 기록',
                '열람·운영 변경 이력 확인',
                Icons.history,
                widget.operationsRepository == null ? null : () => _module(AdminModule.history),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: widget.onAccount,
                icon: const Icon(Icons.person_outline),
                label: const Text('내 계정 · 권한 확인'),
              ),
              TextButton(onPressed: widget.onSignOut, child: const Text('로그아웃')),
            ],
          ),
        ),
      ),
    ),
  );
  Widget _metric(String label, int? count) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: context.palette.surface,
      borderRadius: YakriRadius.lgAll,
      border: Border.all(color: context.palette.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: context.palette.textSecondary)),
        const SizedBox(height: 8),
        Text(
          count == null ? '—' : '$count건',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: context.palette.accent, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
  Widget _action(String title, String subtitle, IconData icon, VoidCallback? callback) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: context.palette.surface,
      borderRadius: YakriRadius.lgAll,
      child: InkWell(
        onTap: callback,
        borderRadius: YakriRadius.lgAll,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: YakriRadius.lgAll,
            border: Border.all(color: context.palette.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: context.palette.accent, size: 28),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: TextStyle(color: context.palette.textSecondary, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    ),
  );
}
