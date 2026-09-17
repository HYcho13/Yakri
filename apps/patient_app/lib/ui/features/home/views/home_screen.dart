import 'dart:async';

import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';
import 'package:yakri_patient/ui/core/theme/yakri_colors.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/auth/views/auth_screen.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';
import 'package:yakri_patient/ui/features/search/views/prescription_review_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.authRepository,
    required this.agreementRepository,
    super.key,
  });

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription<AuthUser?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = widget.authRepository.authStateChanges.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _openAccount() async {
    final user = widget.authRepository.currentUser;
    if (user == null) {
      await Navigator.of(context).push<bool>(
        YakriRoute<bool>(
          builder: (_) => AuthScreen(
            repository: widget.authRepository,
            agreementRepository: widget.agreementRepository,
          ),
        ),
      );
      if (mounted) setState(() {});
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('로그인 계정', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(user.email),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: () async {
                  await widget.authRepository.signOut();
                  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                },
                child: const Text('로그아웃'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Yakri',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            key: const Key('account-button'),
            onPressed: _openAccount,
            tooltip: widget.authRepository.currentUser == null ? '로그인' : '내 계정',
            icon: Icon(
              widget.authRepository.currentUser == null
                  ? Icons.person_outline_rounded
                  : Icons.account_circle_rounded,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 32),
            children: [
              const Text(
                '헛걸음 없이\n확인하고 방문하세요',
                style: TextStyle(
                  color: YakriColors.inkNavy,
                  fontSize: 30,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '주변 참여 약국에 처방약 조제 상담 가능 여부를 한 번에 문의해요.',
                style: TextStyle(color: YakriColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 28),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.document_scanner_outlined, size: 36),
                      const SizedBox(height: 16),
                      Text(
                        '처방전으로 찾기',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '이미지는 기기에서 읽고, 확인한 약품 정보만 문의에 사용합니다.',
                        style: TextStyle(
                          color: YakriColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        key: const Key('prescription-search-button'),
                        onPressed: () => Navigator.of(context).push(
                          YakriRoute<void>(
                            builder: (_) => PrescriptionReviewScreen(
                              repository: const MockPharmacyRepository(),
                              authRepository: widget.authRepository,
                              agreementRepository: widget.agreementRepository,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('처방전 촬영하기'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                key: const Key('direct-search-button'),
                onPressed: () => Navigator.of(context).push(
                  YakriRoute<void>(
                    builder: (_) => MedicineSearchScreen(
                      repository: const MockPharmacyRepository(),
                      authRepository: widget.authRepository,
                      agreementRepository: widget.agreementRepository,
                    ),
                  ),
                ),
                icon: const Icon(Icons.search_rounded),
                label: const Text('약품명 직접 검색'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              const SizedBox(height: 24),
              const _SafetyNotice(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SafetyNotice extends StatelessWidget {
  const _SafetyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: YakriColors.roadIvory,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              '앱의 정보는 방문 전 확인을 돕습니다. 최종 조제와 대체조제 판단은 현장 약사에게 있습니다.',
              style: TextStyle(height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}
