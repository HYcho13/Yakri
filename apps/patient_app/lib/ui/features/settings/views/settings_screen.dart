import 'package:yakri_patient/data/services/pending_demo_requests.dart';
import 'package:yakri_patient/ui/features/help/views/service_help_screen.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/data/repositories/operations_repository.dart';
import 'package:yakri_patient/ui/features/support/views/support_screen.dart';
import 'package:yakri_patient/ui/core/localization/yakri_localization.dart';
import 'package:yakri_patient/ui/core/localization/app_language_controller.dart';
import 'package:yakri_patient/domain/models/app_language.dart';
import 'package:yakri_patient/ui/features/settings/views/app_language_screen.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/data/repositories/account_deletion_repository.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/data/repositories/saved_medicine_repository.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/settings/views/account_screen.dart';
import 'package:yakri_patient/ui/features/settings/views/agreement_history_screen.dart';
import 'package:yakri_patient/ui/core/views/legal_document_screen.dart';
import 'package:yakri_patient/ui/features/settings/widgets/settings_group.dart';
import 'package:yakri_patient/ui/features/medications/views/saved_medicines_screen.dart';
import 'package:yakri_patient/ui/features/shop/views/orders_view.dart';
import 'package:yakri_patient/domain/models/app_preferences.dart';
import 'package:yakri_patient/ui/core/preferences/app_preferences_controller.dart';
import 'package:yakri_patient/ui/features/settings/views/display_settings_screen.dart';
import 'package:yakri_patient/ui/features/settings/views/notification_settings_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.authRepository,
    required this.agreementRepository,
    super.key,
    this.locationRepository,
    this.savedMedicineRepository,
    this.onSwitchToPatient,
    this.onOpenInquiryHistory,
    this.onFindPharmacy,
  });

  final AuthRepository authRepository;
  final VoidCallback? onSwitchToPatient;
  final VoidCallback? onOpenInquiryHistory;
  final VoidCallback? onFindPharmacy;
  final AgreementRepository agreementRepository;
  final LocationRepository? locationRepository;
  final SavedMedicineRepository? savedMedicineRepository;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Future<bool> _agreements = widget.agreementRepository.hasAcceptedRequiredAgreements();

  Future<void> _clearPendingRequests() async {
    final owner = widget.authRepository.currentUser?.id;
    if (owner == null) return;
    final english = context.l10n.localeName.startsWith('en');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(english ? 'Clear unresolved requests?' : '미확인 요청을 초기화할까요?'),
        content: Text(
          english
              ? 'First check your inquiry history and make sure no request is still being sent. Clearing retry IDs can create a duplicate if an earlier request was received.'
              : '먼저 문의 기록을 확인하고 전송 중인 요청이 없는지 확인해 주세요. 재시도 정보를 지우면 이미 접수된 문의가 중복될 수 있어요.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(english ? 'Cancel' : '취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(english ? 'Clear after checking' : '확인 후 초기화'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || widget.authRepository.currentUser?.id != owner) return;
    try {
      await PendingDemoRequests().clearOwner(owner);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(english ? 'Retry information cleared.' : '재시도 정보를 초기화했어요.')),
        );
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(english ? 'Could not clear retry information.' : '재시도 정보를 지우지 못했어요.'),
          ),
        );
      }
    }
  }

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
    extendBodyBehindAppBar: true,
    appBar: YakriAppBar(
      context: context,
      title: Text(context.l10n.myInfoTab),
      translucent: true,
    ),
    body: SafeArea(
      top: false,
      child: AdaptiveBody(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            0,
            MediaQuery.paddingOf(context).top + kToolbarHeight + 26,
            0,
            32,
          ),
          children: [
            Text(
              context.l10n.myInfoTab,
              style: Theme.of(context).textTheme.headlineLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.settingsDescription,
              style: TextStyle(color: context.palette.textSecondary),
            ),
            const SizedBox(height: 26),
            if (widget.onSwitchToPatient != null) ...[
              SettingsGroup(
                title: '화면 모드',
                children: [
                  SettingsActionRow(
                    key: const Key('switch-to-patient-mode'),
                    icon: LucideIcons.userRound,
                    title: '일반 사용자로 전환하기',
                    subtitle: '관리자 로그인은 유지하고 약품 검색 화면을 사용합니다',
                    onTap: widget.onSwitchToPatient!,
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
            Material(
              color: context.palette.surface,
              borderRadius: BorderRadius.circular(YakriRadius.xl),
              child: InkWell(
                enableFeedback: false,
                key: const Key('settings-account-entry'),
                onTap: YakriButtonHaptics.tap(_openAccount),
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
                            Text(
                              context.l10n.myAccount,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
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
              title: '내 기록',
              children: [
                if (widget.savedMedicineRepository case final medicines?)
                  SettingsActionRow(
                    key: const Key('settings-saved-medicines'),
                    icon: LucideIcons.pill,
                    title: '복용 중인 약',
                    subtitle: '다시 문의할 약을 기기에 저장해요',
                    onTap: () => Navigator.of(context).push(
                      YakriRoute<void>(builder: (_) => SavedMedicinesScreen(repository: medicines)),
                    ),
                  ),
                SettingsActionRow(
                  key: const Key('settings-orders'),
                  icon: LucideIcons.package,
                  title: '주문 내역',
                  subtitle: '미리 결제한 상품의 준비·배달 상태',
                  onTap: () => Navigator.of(context).push(
                    YakriRoute<void>(builder: (_) => const OrdersScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            SettingsGroup(
              title: context.l10n.appUsage,
              children: [
                SettingsActionRow(
                  key: const Key('settings-service-help'),
                  icon: LucideIcons.circleHelp,
                  title: context.l10n.localeName.startsWith('en') ? 'Service help' : '서비스 이용 도움말',
                  subtitle: context.l10n.localeName.startsWith('en')
                      ? 'On-device guide to using YakRi'
                      : '기기 안에서 확인하는 사용 방법 안내',
                  onTap: () => Navigator.of(context).push(
                    YakriRoute<void>(
                      builder: (_) => ServiceHelpScreen(
                        onOpenHistory: widget.onOpenInquiryHistory,
                        onFindPharmacy: widget.onFindPharmacy,
                      ),
                    ),
                  ),
                ),
                if (widget.authRepository.currentUser != null)
                  SettingsActionRow(
                    key: const Key('settings-clear-pending-inquiries'),
                    icon: LucideIcons.refreshCw,
                    title: context.l10n.localeName.startsWith('en')
                        ? 'Unresolved inquiry requests'
                        : '미확인 문의 요청 관리',
                    subtitle: context.l10n.localeName.startsWith('en')
                        ? 'Review before clearing retry information'
                        : '문의 기록을 확인한 뒤 재시도 정보 초기화',
                    onTap: _clearPendingRequests,
                  ),
                SettingsActionRow(
                  icon: LucideIcons.languages,
                  title: context.l10n.appLanguage,
                  subtitle: switch (AppLanguageScope.maybeOf(context)?.language ??
                      AppLanguage.system) {
                    AppLanguage.system => context.l10n.languageSystem,
                    AppLanguage.korean => context.l10n.languageKo,
                    AppLanguage.english => context.l10n.languageEn,
                  },
                  onTap: AppLanguageScope.maybeOf(context) == null
                      ? null
                      : () => Navigator.of(context).push(
                          YakriRoute<void>(
                            builder: (_) =>
                                AppLanguageScreen(controller: AppLanguageScope.maybeOf(context)!),
                          ),
                        ),
                ),
                SettingsActionRow(
                  key: const Key('settings-display'),
                  icon: LucideIcons.sunMoon,
                  title: '화면',
                  subtitle: _displaySummary(AppPreferencesScope.maybeOf(context)?.preferences),
                  onTap: AppPreferencesScope.maybeOf(context) == null
                      ? null
                      : () => Navigator.of(context).push(
                          YakriRoute<void>(builder: (_) => const DisplaySettingsScreen()),
                        ),
                ),
                SettingsActionRow(
                  key: const Key('settings-notifications'),
                  icon: LucideIcons.bell,
                  title: '알림',
                  subtitle:
                      '${AppPreferencesScope.maybeOf(context)?.preferences.enabledKinds ?? 3}개 종류 켜짐 · 인앱·푸시',
                  onTap: AppPreferencesScope.maybeOf(context) == null
                      ? null
                      : () => Navigator.of(context).push(
                          YakriRoute<void>(builder: (_) => const NotificationSettingsScreen()),
                        ),
                ),
                SettingsActionRow(
                  icon: LucideIcons.mapPin,
                  title: context.l10n.locationPermission,
                  subtitle: context.l10n.locationPermissionHint,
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
                    title: context.l10n.consentHistory,
                    subtitle: snapshot.hasError
                        ? context.l10n.consentError
                        : snapshot.data == true
                        ? context.l10n.consentAccepted
                        : context.l10n.consentPending,
                    trailing: snapshot.connectionState == ConnectionState.waiting
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : null,
                    onTap: snapshot.connectionState == ConnectionState.waiting
                        ? null
                        : _openAgreementHistory,
                  ),
                ),
              ],
            ),
            SettingsGroup(
              title: context.l10n.policies,
              children: [
                SettingsActionRow(
                  icon: LucideIcons.fileText,
                  title: context.l10n.terms,
                  onTap: () => _openLegalDocument(LegalDocument.terms),
                ),
                SettingsActionRow(
                  icon: LucideIcons.shieldCheck,
                  title: context.l10n.privacy,
                  onTap: () => _openLegalDocument(LegalDocument.privacy),
                ),
                SettingsActionRow(
                  icon: LucideIcons.shieldAlert,
                  title: context.l10n.privacyPrinciples,
                  subtitle: context.l10n.privacyHint,
                  onTap: () => _showPrivacy(context),
                ),
                SettingsActionRow(
                  icon: LucideIcons.ban,
                  title: context.l10n.serviceBoundaries,
                  subtitle: context.l10n.serviceScopeHint,
                  onTap: () => _showServiceBoundaries(context),
                ),
              ],
            ),
            if (widget.authRepository is StaffAccountProvider &&
                (widget.authRepository as StaffAccountProvider).staffAccounts
                    is OperationsProvider) ...[
              SettingsGroup(
                title: '고객 지원',
                children: [
                  SettingsActionRow(
                    key: const Key('settings-support'),
                    icon: LucideIcons.messageCircle,
                    title: '고객 문의',
                    subtitle: '문의 접수와 운영자 답변 확인',
                    onTap: () => Navigator.of(context).push(
                      YakriRoute<void>(
                        builder: (_) => SupportScreen(
                          repository:
                              ((widget.authRepository as StaffAccountProvider).staffAccounts
                                      as OperationsProvider)
                                  .operations,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
            SettingsGroup(
              title: context.l10n.dataManagement,
              children: [
                SettingsActionRow(
                  icon: LucideIcons.trash2,
                  title: context.l10n.deleteAllData,
                  subtitle: context.l10n.deleteAllHint,
                  destructive: true,
                  onTap: () => _showDeleteConfirmation(context),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                context.l10n.medicalBoundary,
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
    builder: (context) => SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.privacyPrinciples,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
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

  Future<void> _openLegalDocument(LegalDocument document) => Navigator.of(context).push(
    YakriRoute<void>(builder: (_) => LegalDocumentScreen(document: document)),
  );

  Future<void> _openAgreementHistory() async {
    await Navigator.of(context).push(
      YakriRoute<void>(
        builder: (_) => AgreementHistoryScreen(repository: widget.agreementRepository),
      ),
    );
    if (mounted) {
      setState(() {
        _agreements = widget.agreementRepository.hasAcceptedRequiredAgreements();
      });
    }
  }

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
              onPressed: YakriButtonHaptics.tap(() => Navigator.of(dialogContext).pop()),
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
    await const SharedPreferencesSavedMedicineRepository().saveAll(const []);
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
                onPressed: YakriButtonHaptics.tap(
                  _submitting ? null : () => setState(() => _obscurePassword = !_obscurePassword),
                ),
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
        onPressed: YakriButtonHaptics.tap(
          _submitting ? null : () => Navigator.of(context).pop(false),
        ),
        child: const Text('취소'),
      ),
      FilledButton(
        key: const Key('delete-account-submit'),
        onPressed: YakriButtonHaptics.tap(
          _confirmed && _passwordController.text.isNotEmpty && !_submitting ? _submit : null,
        ),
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

String _displaySummary(AppPreferences? preferences) {
  final prefs = preferences ?? const AppPreferences();
  final theme = switch (prefs.themeMode) {
    ThemeMode.system => '시스템 설정',
    ThemeMode.light => '라이트',
    ThemeMode.dark => '다크',
  };
  return '$theme · 글자 ${prefs.textSize.label}';
}
