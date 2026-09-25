import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/domain/models/required_agreements.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/features/auth/view_models/agreement_view_model.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';

class AgreementScreen extends StatefulWidget {
  const AgreementScreen({required this.repository, super.key});

  final AgreementRepository repository;

  @override
  State<AgreementScreen> createState() => _AgreementScreenState();
}

class _AgreementScreenState extends State<AgreementScreen> {
  late final AgreementViewModel _viewModel;
  var _acceptedServiceTerms = false;
  var _acceptedPrivacyPolicy = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _viewModel = AgreementViewModel(widget.repository)..addListener(_refresh);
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

  Future<void> _submit() async {
    if (!_acceptedServiceTerms || !_acceptedPrivacyPolicy) {
      setState(() => _errorMessage = '두 필수 문서에 모두 동의해 주세요.');
      return;
    }

    setState(() => _errorMessage = null);
    final accepted = await _viewModel.acceptRequiredAgreements();
    if (mounted && accepted) Navigator.of(context).pop(true);
  }

  void _showPolicy(String title, String body) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text(body, style: const TextStyle(height: 1.55)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('agreement-screen'),
      appBar: YakriAppBar(context: context, title: const Text('필수 약관 확인')),
      body: SafeArea(
        child: AdaptiveBody(
          maxWidth: 520,
          child: ListView(
            padding: const EdgeInsets.only(top: 20, bottom: 32),
            children: [
              Text(
                '문의 전에 최신 약관을\n확인해 주세요',
                style: TextStyle(
                  color: context.palette.textPrimary,
                  fontSize: 28,
                  height: 1.25,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '약관 버전이 변경되면 다시 안내해 드려요. 동의 기록은 계정과 문서 버전만 저장합니다.',
                style: TextStyle(color: context.palette.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 22),
              _AgreementTile(
                key: const Key('required-service-terms-checkbox'),
                value: _acceptedServiceTerms,
                label: '[필수] 서비스 이용약관',
                version: RequiredAgreementVersions.serviceTerms,
                onChanged: (value) => setState(() => _acceptedServiceTerms = value),
                onOpen: () => _showPolicy(
                  '서비스 이용약관 핵심 안내',
                  'Yakri는 약국의 직접 응답을 전달하며 의약품을 추천하거나 조제 가능 여부를 확정하지 않습니다. 현재는 프로토타입용 핵심 안내이며 출시 전 전문 검토를 거친 약관으로 교체합니다.',
                ),
              ),
              _AgreementTile(
                key: const Key('required-privacy-policy-checkbox'),
                value: _acceptedPrivacyPolicy,
                label: '[필수] 개인정보 처리방침',
                version: RequiredAgreementVersions.privacyPolicy,
                onChanged: (value) => setState(() => _acceptedPrivacyPolicy = value),
                onOpen: () => _showPolicy(
                  '개인정보 처리방침 핵심 안내',
                  '계정에는 이메일만 사용합니다. 처방전 원본과 정확한 위치는 기본적으로 서버에 저장하지 않습니다. 현재는 프로토타입용 핵심 안내이며 출시 전 보관 기간과 삭제 절차를 포함한 전문으로 교체합니다.',
                ),
              ),
              if ((_errorMessage ?? _viewModel.errorMessage) != null) ...[
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    (_errorMessage ?? _viewModel.errorMessage)!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              FilledButton(
                key: const Key('agreement-submit-button'),
                onPressed: _viewModel.isSubmitting ? null : _submit,
                child: _viewModel.isSubmitting
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Text('동의하고 문의 계속하기'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgreementTile extends StatelessWidget {
  const _AgreementTile({
    required this.value,
    required this.label,
    required this.version,
    required this.onChanged,
    required this.onOpen,
    super.key,
  });

  final bool value;
  final String label;
  final String version;
  final ValueChanged<bool> onChanged;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Checkbox(value: value, onChanged: (next) => onChanged(next ?? false)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label),
                  Text(
                    '버전 $version',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(onPressed: onOpen, child: const Text('보기')),
          ],
        ),
      ),
    );
  }
}
