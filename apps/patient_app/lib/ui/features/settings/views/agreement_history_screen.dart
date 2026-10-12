import 'package:yakri_patient/data/repositories/consent_evidence_repository.dart';
import 'package:yakri_patient/ui/features/consent/views/consent_evidence_history_screen.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/domain/models/required_agreements.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';

class AgreementHistoryScreen extends StatefulWidget {
  const AgreementHistoryScreen({required this.repository, super.key});

  final AgreementRepository repository;

  @override
  State<AgreementHistoryScreen> createState() => _AgreementHistoryScreenState();
}

class _AgreementHistoryScreenState extends State<AgreementHistoryScreen> {
  late Future<List<AgreementAcceptance>> _history = widget.repository.fetchAgreementHistory();
  bool _withdrawing = false;

  void _reload() {
    setState(() {
      _history = widget.repository.fetchAgreementHistory();
    });
  }

  Future<void> _withdraw() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('필수 동의를 철회할까요?'),
        content: const Text('철회하면 새 약국 문의를 보낼 수 없습니다. 다시 이용하려면 현재 약관과 개인정보 처리방침에 동의해야 합니다.'),
        actions: [
          TextButton(
            onPressed: YakriButtonHaptics.tap(() => Navigator.of(context).pop(false)),
            child: const Text('취소'),
          ),
          FilledButton(
            key: const Key('confirm-agreement-withdrawal'),
            onPressed: YakriButtonHaptics.tap(() => Navigator.of(context).pop(true)),
            child: const Text('동의 철회'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _withdrawing = true);
    try {
      await widget.repository.withdrawRequiredAgreements();
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('필수 동의를 철회했어요.')));
    } on AgreementRepositoryException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _withdrawing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: const Text('동의 내역')),
    body: SafeArea(
      child: AdaptiveBody(
        child: FutureBuilder<List<AgreementAcceptance>>(
          future: _history,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('동의 내역을 불러오지 못했어요.'),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: YakriButtonHaptics.tap(_reload),
                      child: const Text('다시 시도'),
                    ),
                  ],
                ),
              );
            }
            final history = snapshot.data ?? const <AgreementAcceptance>[];
            final accepted = RequiredAgreementVersions.areAccepted(history);
            return ListView(
              padding: const EdgeInsets.fromLTRB(0, 28, 0, 40),
              children: [
                Text('동의 내역', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  accepted ? '현재 필수 문서에 동의한 상태입니다.' : '현재 필수 동의가 완료되지 않았습니다.',
                  style: TextStyle(color: context.palette.textSecondary),
                ),
                const SizedBox(height: 24),
                if (widget.repository is ConsentEvidenceProvider)
                  OutlinedButton(
                    key: const Key('stored-consent-evidence'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ConsentEvidenceHistoryScreen(
                          repository:
                              (widget.repository as ConsentEvidenceProvider).consentEvidence,
                        ),
                      ),
                    ),
                    child: Text(
                      Localizations.localeOf(context).languageCode == 'en'
                          ? 'Stored consent records and signatures'
                          : '보관된 동의·서명 확인',
                    ),
                  ),
                if (history.isEmpty) const Text('기록된 동의 내역이 없습니다.'),
                for (final item in history)
                  Card(
                    child: ListTile(
                      title: Text(
                        item.document == AgreementDocument.serviceTerms ? '서비스 이용약관' : '개인정보 처리방침',
                      ),
                      subtitle: Text(
                        '버전 ${item.version}\n동의 ${_date(item.agreedAt)}'
                        '${item.isWithdrawn ? '\n철회 ${_date(item.withdrawnAt)}' : ''}',
                      ),
                      isThreeLine: true,
                      trailing: Text(item.isWithdrawn ? '철회됨' : '동의 중'),
                    ),
                  ),
                if (accepted) ...[
                  const SizedBox(height: 24),
                  OutlinedButton(
                    key: const Key('withdraw-required-agreements'),
                    onPressed: YakriButtonHaptics.tap(_withdrawing ? null : _withdraw),
                    child: Text(_withdrawing ? '철회 중…' : '필수 동의 철회'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '철회 후 새 문의 전송이 제한됩니다. 기존 계정과 문의 기록은 계정 삭제 전까지 유지됩니다.',
                    style: TextStyle(color: context.palette.textSecondary, height: 1.5),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    ),
  );

  String _date(DateTime? value) {
    if (value == null) return '시각 확인 불가';
    final local = value.toLocal();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}';
  }
}
