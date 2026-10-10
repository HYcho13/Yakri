import 'package:yakri_patient/ui/features/settings/views/settings_screen.dart';
import 'package:yakri_patient/data/repositories/operations_repository.dart';
import 'package:yakri_patient/domain/models/admin_review.dart';
import 'package:yakri_patient/data/repositories/admin_review_repository.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_review_list_screen.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_home_screen.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/profile_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_radius.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/auth/views/auth_screen.dart';
import 'package:yakri_patient/ui/features/settings/widgets/settings_group.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({
    required this.authRepository,
    required this.agreementRepository,
    super.key,
    this.staffRepository,
  });

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final StaffAccountRepository? staffRepository;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _nameController = TextEditingController();
  bool _savingName = false, _openingWorkspace = false;
  StaffAccountContext? _role;
  String? _roleError;
  StaffAccountRepository? get _staff =>
      widget.staffRepository ??
      (widget.authRepository is StaffAccountProvider
          ? (widget.authRepository as StaffAccountProvider).staffAccounts
          : null);
  Future<void> _loadRole() async {
    final id = widget.authRepository.currentUser?.id;
    if (id == null) return;
    setState(() {
      _roleError = null;
      _role = null;
    });
    try {
      final role = await _staff?.accountContext() ?? const StaffAccountContext(canRespond: false);
      if (mounted && widget.authRepository.currentUser?.id == id) setState(() => _role = role);
    } catch (_) {
      if (mounted && widget.authRepository.currentUser?.id == id) {
        setState(() => _roleError = '계정 권한을 확인하지 못했어요.');
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _loadName();
    _loadRole();
  }

  Future<void> _openWorkspace() async {
    final repository = _staff;
    final id = widget.authRepository.currentUser?.id;
    if (_openingWorkspace || repository == null || id == null) return;
    setState(() => _openingWorkspace = true);
    try {
      final role = await repository.accountContext();
      if (!mounted || widget.authRepository.currentUser?.id != id) return;
      setState(() => _role = role);
      if (!role.canAdmin && !role.canRespond) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('업무 권한을 다시 확인해 주세요.')));
        return;
      }
      final navigator = Navigator.of(context);
      Future<void> signOut() async {
        await widget.authRepository.signOut();
        if (navigator.mounted) navigator.popUntil((route) => route.isFirst);
      }

      await navigator.push(
        YakriRoute<void>(
          builder: (_) => role.canAdmin
              ? AdminHomeScreen(
                  operationsRepository: repository is OperationsProvider
                      ? (repository as OperationsProvider).operations
                      : null,
                  authRepository: widget.authRepository,
                  agreementRepository: widget.agreementRepository,
                  email: widget.authRepository.currentUser?.email ?? '',
                  onOpenReview: () async {
                    if (repository is! AdminReviewProvider) {
                      throw const AdminReviewException('관리자 검토 서비스를 연결하지 못했어요.');
                    }
                    await navigator.push(
                      YakriRoute<void>(
                        builder: (_) => AdminReviewListScreen(
                          repository: (repository as AdminReviewProvider).adminReviews,
                        ),
                      ),
                    );
                  },
                  onAccount: () async {
                    navigator.pop();
                  },
                  onSignOut: signOut,
                  onPatientMode: () => navigator.popUntil((route) => route.isFirst),
                )
              : StaffWorkspaceScreen(
                  repository: repository,
                  onAccount: () async {
                    navigator.pop();
                  },
                  onSettings: () async {
                    await navigator.push(
                      YakriRoute<void>(
                        builder: (_) => SettingsScreen(
                          authRepository: widget.authRepository,
                          agreementRepository: widget.agreementRepository,
                          onSwitchToPatient: () => navigator.popUntil((route) => route.isFirst),
                        ),
                      ),
                    );
                  },
                  onSignOut: signOut,
                  onPatientMode: () => navigator.popUntil((route) => route.isFirst),
                ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('업무 권한과 연결을 확인하지 못했어요.')));
      }
    } finally {
      if (mounted) setState(() => _openingWorkspace = false);
    }
  }

  Future<void> _loadName() async {
    final repository = widget.authRepository;
    if (repository is! ProfileRepository || repository.currentUser == null) return;
    try {
      final name = await (repository as ProfileRepository).fetchDisplayName();
      if (mounted) {
        _nameController.text = name;
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('닉네임을 불러오지 못했어요.')),
        );
      }
    }
  }

  Future<void> _saveName() async {
    final repository = widget.authRepository;
    if (repository is! ProfileRepository) return;
    setState(() => _savingName = true);
    try {
      await (repository as ProfileRepository).updateDisplayName(_nameController.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('닉네임을 저장했어요. 웹에서도 확인할 수 있습니다.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('닉네임을 저장하지 못했어요. 다시 시도해 주세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => _savingName = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    await Navigator.of(context).push<bool>(
      YakriRoute<bool>(
        builder: (_) => AuthScreen(
          repository: widget.authRepository,
          agreementRepository: widget.agreementRepository,
        ),
      ),
    );
    if (!mounted) return;
    if (widget.authRepository.currentUser != null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {});
    }
  }

  Future<void> _signOut() async {
    await widget.authRepository.signOut();
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final email = widget.authRepository.currentUser?.email;
    return Scaffold(
      appBar: YakriAppBar(context: context, title: const Text('계정')),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, 28, 0, 32),
            children: [
              Text(
                '내 계정',
                style: Theme.of(context).textTheme.headlineLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text('로그인 상태와 개인 정보를 확인할 수 있어요.', style: TextStyle(color: palette.textSecondary)),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(YakriRadius.xl),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(color: palette.navySoft, shape: BoxShape.circle),
                      child: Icon(LucideIcons.userRound, color: palette.accent, size: 28),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      email == null ? '로그인이 필요해요' : '연결된 계정',
                      style: TextStyle(color: palette.textSecondary, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      email ?? '로그인하면 문의 기록을 안전하게 볼 수 있어요.',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    if (email != null) ...[
                      const SizedBox(height: 24),
                      Text('계정 유형', style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 8),
                      Text(
                        _role?.roleLabel ?? _roleError ?? '서버 권한 확인 중…',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (_role?.registration != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          '약사 신청: ${switch (_role!.registration!['status']) {
                            'pending' => '검토 대기',
                            'approved' => '승인 완료',
                            'rejected' => '보완 필요 · 반려',
                            'withdrawn' => '권한 철회',
                            _ => '상태 확인 필요',
                          }}',
                        ),
                      ],
                      if (_role?.pharmacyNames.isNotEmpty ?? false)
                        Text('소속 약국: ${_role!.pharmacyNames.join(', ')}'),
                      if (_role?.canAdmin ?? false)
                        const Text('약사 가입 검토·승인 관리 권한이 있습니다. 약사 자격 승인은 별도입니다.'),
                      TextButton(onPressed: _loadRole, child: const Text('계정 권한 새로고침')),
                      if ((_role?.canAdmin ?? false) || (_role?.canRespond ?? false))
                        OutlinedButton.icon(
                          key: const Key('account-workspace-action'),
                          onPressed: _openingWorkspace ? null : _openWorkspace,
                          icon: const Icon(Icons.work_outline),
                          label: Text(
                            _openingWorkspace
                                ? '권한 확인 중…'
                                : (_role!.canAdmin ? '운영자 화면 열기' : '약국 업무 화면 열기'),
                          ),
                        ),
                    ],
                    if (email != null && widget.authRepository is ProfileRepository) ...[
                      const SizedBox(height: 24),
                      TextField(
                        controller: _nameController,
                        maxLength: 40,
                        decoration: const InputDecoration(labelText: '닉네임'),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: YakriButtonHaptics.tap(_savingName ? null : _saveName),
                          child: Text(_savingName ? '저장 중…' : '닉네임 저장'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 30),
              SettingsGroup(
                title: '계정 관리',
                children: [
                  SettingsActionRow(
                    key: const Key('account-auth-action'),
                    icon: email == null ? LucideIcons.logIn : LucideIcons.logOut,
                    title: email == null ? '로그인' : '로그아웃',
                    subtitle: email == null ? '계정으로 문의 내역을 확인하세요' : '이 기기에서 계정 연결을 해제합니다',
                    onTap: email == null ? _signIn : _signOut,
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '문의 기록은 로그인한 본인만 확인할 수 있습니다.',
                  style: TextStyle(color: palette.textSecondary, fontSize: 13, height: 1.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
