import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:yakri_patient/data/repositories/account_deletion_repository.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/data/repositories/saved_medicine_repository.dart';
import 'package:yakri_patient/ui/core/legal_document_urls.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/settings/views/account_screen.dart';
import 'package:yakri_patient/ui/features/settings/widgets/settings_group.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.authRepository,
    required this.agreementRepository,
    super.key,
    this.locationRepository,
    this.savedMedicineRepository,
  });

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final LocationRepository? locationRepository;
  final SavedMedicineRepository? savedMedicineRepository;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Future<bool> _agreements = widget.agreementRepository.hasAcceptedRequiredAgreements();

  Future<void> _openAccount() async {
    await Navigator.of(context).push<bool>(
      YakriRoute<bool>(
        builder: (_) => AccountScreen(
          authRepository: widget.authRepository,
          agreementRepository: widget.agreementRepository,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: YakriAppBar(context: context, title: const Text('설정')),
    body: SafeArea(
      child: AdaptiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 26, 0, 32),
          children: [
            Text(
              '설정',
              style: Theme.of(context).textTheme.headlineLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text('계정과 앱의 사용 환경을 관리하세요.', style: TextStyle(color: context.palette.textSecondary)),
            const SizedBox(height: 26),
            Material(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(YakriRadius.xl),
              child: InkWell(
                key: const Key('settings-account-entry'),
                onTap: _openAccount,
                borderRadius: BorderRadius.circular(YakriRadius.xl),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(YakriRadius.xl),
                    border: Border.all(color: context.palette.border),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 27,
                        backgroundColor: context.palette.navySoft,
                        child: Icon(LucideIcons.userRound, color: context.palette.accent),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('내 계정', style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 4),
                            Text(
                              widget.authRepository.currentUser?.email ?? '로그인하고 기록 확인하기',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: context.palette.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        LucideIcons.chevronRight,
                        color: context.palette.textSecondary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
            SettingsGroup(
              title: '앱 사용',
              children: [
                SettingsActionRow(
                  icon: LucideIcons.mapPin,
                  title: '위치 권한 설정',
                  subtitle: '기기 설정에서 위치 권한 변경',
                  trailing: Icon(
                    LucideIcons.arrowUpRight,
                    size: 18,
                    color: context.palette.textSecondary,
                  ),
                  onTap: widget.locationRepository?.openAppSettings,
                ),
                FutureBuilder<bool>(
                  future: _agreements,
                  builder: (_, snapshot) => SettingsActionRow(
                    icon: LucideIcons.clipboardCheck,
                    title: '동의 내역 보기 / 철회',
                    subtitle: snapshot.hasError
                        ? '동의 상태를 불러오지 못했어요'
                        : snapshot.data == true
                        ? '동의 완료'
                        : '동의 전',
                    trailing: snapshot.connectionState == ConnectionState.waiting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : null,
                    onTap: snapshot.connectionState == ConnectionState.waiting
                        ? null
                        : () => _showAgreements(context, snapshot.data == true),
                  ),
                ),
              ],
            ),
            SettingsGroup(
              title: '정보 및 정책',
              children: [
                SettingsActionRow(
                  icon: LucideIcons.fileText,
                  title: '서비스 이용약관',
                  trailing: Icon(
                    LucideIcons.arrowUpRight,
                    size: 18,
                    color: context.palette.textSecondary,
                  ),
                  onTap: () => _openLegalDocument(LegalDocumentUrls.terms),
                ),
                SettingsActionRow(
                  icon: LucideIcons.shieldCheck,
                  title: '개인정보 처리방침',
                  trailing: Icon(
                    LucideIcons.arrowUpRight,
                    size: 18,
                    color: context.palette.textSecondary,
                  ),
                  onTap: () => _openLegalDocument(LegalDocumentUrls.privacy),
                ),
                SettingsActionRow(
                  icon: LucideIcons.shieldAlert,
                  title: '개인정보 처리 원칙',
                  subtitle: '수집·이용·보관 범위',
                  onTap: () => _showPrivacy(context),
                ),
                SettingsActionRow(
                  icon: LucideIcons.ban,
                  title: '이 앱이 하지 않는 것',
                  subtitle: '서비스 범위 확인',
                  onTap: () => _showServiceBoundaries(context),
                ),
              ],
            ),
            SettingsGroup(
              title: '데이터 관리',
              children: [
                SettingsActionRow(
                  icon: LucideIcons.trash2,
                  title: '내 데이터 전체 삭제',
                  subtitle: '계정과 저장된 데이터를 영구 삭제',
                  destructive: true,
                  onTap: () => _showDeleteConfirmation(context),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Yakri는 약을 추천하거나 조제 가능 여부를 확정하지 않습니다. 최종 판단은 현장 약사에게 있습니다.',
                style: TextStyle(color: context.palette.textSecondary, height: 1.5, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _showPrivacy(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => const SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('개인정보 처리 원칙', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              SizedBox(height: 16),
              Text(
                '• 처방전 이미지는 기기에서만 판독하고 즉시 삭제합니다.\n• 이름·주민번호·주소·전화번호와 OCR 원문은 문의 서버로 보내지 않습니다.\n• 정확한 좌표는 참여 약국 수와 거리를 계산하는 RPC 입력으로만 사용하며 저장하지 않습니다.\n• 문의에는 사용자가 확인한 약품명과 반경만 보관합니다.\n• 약국 응답은 유효시간이 지난 뒤 환자 기록에 내용으로 보관하지 않습니다.',
                style: TextStyle(height: 1.65),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> _openLegalDocument(String value) async {
    final opened = await launchUrl(Uri.parse(value), mode: LaunchMode.externalApplication);
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('문서를 열지 못했어요. 잠시 후 다시 시도해 주세요.')),
    );
  }

  Future<void> _showAgreements(BuildContext context, bool accepted) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '동의 내역',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                accepted ? LucideIcons.circleCheck : LucideIcons.circle,
                color: accepted ? context.palette.success : null,
              ),
              title: const Text('서비스 이용약관 · 개인정보 수집 및 이용'),
              subtitle: Text(accepted ? '현재 버전 동의 완료' : '동의 전'),
            ),
            const SizedBox(height: 12),
            Text(
              '필수 동의를 철회하면 새 문의를 보낼 수 없습니다. 철회 실행은 본인 확인이 가능한 인증 서버 연결 후 제공됩니다.',
              style: TextStyle(color: context.palette.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: () => setState(
                () => _agreements = widget.agreementRepository.hasAcceptedRequiredAgreements(),
              ),
              child: const Text('동의 상태 새로고침'),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _showServiceBoundaries(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => const SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Yakri가 하지 않는 것',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 16),
            Text(
              '• 특정 약국을 자동 추천하거나 유료로 우선 노출하지 않습니다.\n'
              '• 시스템이 약국 재고나 조제 가능 여부를 자동으로 확정하지 않습니다.\n'
              '• 가격 비교, 결제, 배송을 제공하지 않습니다.\n'
              '• 대체조제 가능 여부를 앱이 판단하지 않습니다.',
              style: TextStyle(height: 1.7),
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _showDeleteConfirmation(BuildContext context) async {
    final repository = widget.authRepository;
    if (widget.authRepository.currentUser == null || repository is! AccountDeletionRepository) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('계정 삭제를 준비할 수 없어요'),
          content: const Text('로그인 상태와 네트워크 연결을 확인한 뒤 다시 시도해 주세요.'),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('확인'),
            ),
          ],
        ),
      );
      return;
    }
    final deletionRepository = repository as AccountDeletionRepository;

    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteAccountDialog(repository: deletionRepository),
    );
    if (deleted != true) return;
    await widget.savedMedicineRepository?.saveAll(const []);
    if (!context.mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('계정과 저장된 데이터가 삭제됐어요.')),
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.repository});

  final AccountDeletionRepository repository;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _passwordController = TextEditingController();
  bool _confirmed = false;
  bool _submitting = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_confirmed || _passwordController.text.isEmpty || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.repository.deleteCurrentAccount(password: _passwordController.text);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AccountDeletionException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.message;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = '계정 삭제를 완료하지 못했어요. 잠시 후 다시 시도해 주세요.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('정말 삭제할까요?'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '복용 중인 약, 문의 기록, 동의 내역과 계정이 영구 삭제됩니다. 이 작업은 되돌릴 수 없습니다.',
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('delete-account-password'),
            controller: _passwordController,
            obscureText: _obscurePassword,
            enabled: !_submitting,
            autofillHints: const [AutofillHints.password],
            decoration: InputDecoration(
              labelText: '현재 비밀번호',
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? '비밀번호 표시' : '비밀번호 숨기기',
                onPressed: _submitting
                    ? null
                    : () => setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword ? LucideIcons.eye : LucideIcons.eyeOff,
                ),
              ),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
          CheckboxListTile(
            key: const Key('delete-account-confirmation'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _confirmed,
            onChanged: _submitting ? null : (value) => setState(() => _confirmed = value ?? false),
            title: const Text('삭제 범위를 확인했고 영구 삭제에 동의합니다.'),
          ),
          if (_error case final error?) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
        child: const Text('취소'),
      ),
      FilledButton(
        key: const Key('delete-account-submit'),
        onPressed: _confirmed && _passwordController.text.isNotEmpty && !_submitting
            ? _submit
            : null,
        child: _submitting
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('영구 삭제'),
      ),
    ],
  );
}
