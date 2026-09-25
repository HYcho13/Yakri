import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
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
  });

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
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
