import 'package:yakri_patient/ui/features/settings/views/settings_screen.dart';
import 'package:yakri_patient/data/repositories/operations_repository.dart';
import 'package:yakri_patient/data/repositories/admin_review_repository.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_review_list_screen.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_home_screen.dart';
import 'package:yakri_patient/ui/features/settings/views/account_screen.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_agreement_repository.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/ui/features/pharmacy/widgets/staff_business_verification.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';

class StaffAccountGate extends StatefulWidget {
  const StaffAccountGate({
    super.key,
    required this.repository,
    required this.authRepository,
    required this.child,
    this.agreementRepository = const UnavailableAgreementRepository(),
  });
  final StaffAccountRepository repository;
  final AuthRepository authRepository;
  final Widget child;
  final AgreementRepository agreementRepository;
  @override
  State<StaffAccountGate> createState() => _StaffAccountGateState();
}

class _StaffAccountGateState extends State<StaffAccountGate> {
  StaffAccountContext? _account;
  bool _intent = false;
  bool _patientMode = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final context = await widget.repository.accountContext();
      final intent = await widget.repository.staffIntent(
        widget.authRepository.currentUser?.email ?? '',
      );
      if (mounted) {
        setState(() {
          _account = context;
          _intent = intent;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = '계정 유형을 확인하지 못했어요. 다시 시도해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_patientMode) return widget.child;
    if (_account == null) {
      return Scaffold(
        body: Center(
          child: _error == null
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!),
                    TextButton(onPressed: _load, child: const Text('다시 확인')),
                  ],
                ),
        ),
      );
    }
    if (_account!.canAdmin) {
      return AdminHomeScreen(
        operationsRepository: widget.repository is OperationsProvider
            ? (widget.repository as OperationsProvider).operations
            : null,
        authRepository: widget.authRepository,
        agreementRepository: widget.agreementRepository,
        email: widget.authRepository.currentUser?.email ?? '',
        onOpenReview: () async {
          if (widget.repository is! AdminReviewProvider) {
            throw const InquiryRepositoryException('관리자 검토 서비스를 연결하지 못했어요.');
          }
          await Navigator.of(context).push(
            YakriRoute<void>(
              builder: (_) => AdminReviewListScreen(
                repository: (widget.repository as AdminReviewProvider).adminReviews,
              ),
            ),
          );
        },
        onAccount: () async {
          await Navigator.of(context).push(
            YakriRoute<void>(
              builder: (_) => AccountScreen(
                authRepository: widget.authRepository,
                agreementRepository: widget.agreementRepository,
                staffRepository: widget.repository,
              ),
            ),
          );
        },
        onSignOut: widget.authRepository.signOut,
        onPatientMode: () => setState(() => _patientMode = true),
      );
    }
    if (_account!.canRespond) {
      return StaffWorkspaceScreen(
        repository: widget.repository,
        onAccount: () async {
          await Navigator.of(context).push(
            YakriRoute<void>(
              builder: (_) => AccountScreen(
                authRepository: widget.authRepository,
                agreementRepository: widget.agreementRepository,
                staffRepository: widget.repository,
              ),
            ),
          );
        },
        onSettings: () async {
          final navigator = Navigator.of(context);
          await navigator.push(
            YakriRoute<void>(
              builder: (_) => SettingsScreen(
                authRepository: widget.authRepository,
                agreementRepository: widget.agreementRepository,
                onSwitchToPatient: () {
                  navigator.pop();
                  setState(() => _patientMode = true);
                },
              ),
            ),
          );
        },
        onSignOut: widget.authRepository.signOut,
        onPatientMode: () => setState(() => _patientMode = true),
      );
    }
    if (_intent || _account!.registration != null) {
      return StaffRegistrationScreen(
        repository: widget.repository,
        account: _account!,
        email: widget.authRepository.currentUser?.email ?? '',
        onUpdated: _load,
        onSignOut: widget.authRepository.signOut,
        onPatientMode: () => setState(() => _patientMode = true),
      );
    }
    return widget.child;
  }
}

class StaffRegistrationScreen extends StatefulWidget {
  const StaffRegistrationScreen({
    super.key,
    required this.repository,
    required this.account,
    this.email = '',
    required this.onUpdated,
    required this.onSignOut,
    required this.onPatientMode,
  });
  final StaffAccountRepository repository;
  final StaffAccountContext account;
  final String email;
  final Future<void> Function() onUpdated;
  final Future<void> Function() onSignOut;
  final VoidCallback onPatientMode;
  @override
  State<StaffRegistrationScreen> createState() => _StaffRegistrationScreenState();
}

class _StaffRegistrationScreenState extends State<StaffRegistrationScreen> {
  final _name = TextEditingController(),
      _address = TextEditingController(),
      _number = TextEditingController();
  final _applicant = TextEditingController();
  final _phone = TextEditingController(), _birth = TextEditingController();
  bool _birthConsent = false;
  String? _licensePath, _affiliationPath;
  Future<void> _attach(String kind) async {
    if (_busy || widget.repository is! StaffEvidenceUploader) return;
    if (!_consent) {
      setState(() => _error = '증빙 수집·검토 동의에 먼저 체크해 주세요.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final path = await (widget.repository as StaffEvidenceUploader).pickAndUploadEvidence(kind);
      if (mounted && path != null) {
        setState(() {
          if (kind == 'license') {
            _licensePath = path;
          } else {
            _affiliationPath = path;
          }
        });
      }
    } on InquiryRepositoryException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = '증빙을 첨부하지 못했어요. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _consent = false, _busy = false;
  DateTime? _businessVerifiedUntil;
  bool _editingBusiness = false;
  @override
  void initState() {
    super.initState();
    final verified = widget.account.businessVerification;
    if (verified != null) {
      _name.text = verified['pharmacy_name'] as String;
      _address.text = verified['address'] as String;
      _businessVerifiedUntil = DateTime.tryParse(verified['expires_at'] as String? ?? '');
    }
  }

  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _number.dispose();
    _applicant.dispose();
    _phone.dispose();
    _birth.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!(_businessVerifiedUntil?.isAfter(DateTime.now()) ?? false)) {
      setState(() {
        _editingBusiness = true;
        _businessVerifiedUntil = null;
        _error = '공식 사업자 확인 후에 신청할 수 있어요.';
      });
      return;
    }
    if (_name.text.trim().isEmpty ||
        _address.text.trim().isEmpty ||
        !RegExp(r'^[0-9][0-9-]{3,29}$').hasMatch(_number.text.trim()) ||
        _applicant.text.trim().length < 2 ||
        !RegExp(r'^0[0-9]{8,10}$').hasMatch(_phone.text.replaceAll(RegExp(r'[^0-9]'), '')) ||
        (_birth.text.isNotEmpty && !_birthConsent) ||
        _licensePath == null ||
        _affiliationPath == null ||
        !_consent ||
        !(_businessVerifiedUntil?.isAfter(DateTime.now()) ?? false)) {
      setState(() => _error = '사업자 확인·이름·연락처·면허 번호·증빙·수집 동의를 확인해 주세요.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.submitRegistration(
        pharmacyName: _name.text,
        address: _address.text,
        credentialKind: 'pharmacist_license',
        applicantName: _applicant.text,
        contactPhone: _phone.text.replaceAll(RegExp(r'[^0-9]'), ''),
        birthDate: _birth.text.isEmpty ? null : _birth.text,
        birthConsent: _birthConsent,
        licenseObject: _licensePath,
        affiliationObject: _affiliationPath,
        credentialNumber: _number.text,
        consent: _consent,
      );
      _number.clear();
      await widget.onUpdated();
    } on InquiryRepositoryException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = '신청을 접수하지 못했어요. 이미 접수된 신청이 있는지 확인하고 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.account.registration;
    final pending =
        request?['status'] == 'pending' &&
        request?['business_verified_at'] != null &&
        request?['evidence_complete'] == true;
    return Scaffold(
      appBar: YakriAppBar(context: context, title: const Text('약국 담당자 등록')),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            children: [
              Text(
                pending ? '담당자 확인을 기다리고 있어요' : '약국 정보를 등록해 주세요',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              const Text('사업자 확인 후 약사면허와 약국 소속 증빙을 제출해 주세요. 운영자가 면허 진위·본인·소속을 검토한 뒤 승인합니다.'),
              if (request != null) ...[
                const SizedBox(height: 20),
                Text(
                  '${request['pharmacy_name']} · ${request['status'] == 'pending'
                      ? '검토 대기'
                      : request['status'] == 'rejected'
                      ? '반려'
                      : '상태 확인 필요'}',
                ),
                Text('면허 번호: •••• ${request['credential_last4']}'),
                if (request['review_note'] != null) Text('검토 안내: ${request['review_note']}'),
                TextButton(
                  onPressed: _busy ? null : widget.onUpdated,
                  child: const Text('승인 상태 새로고침'),
                ),
              ],
              if (!pending) ...[
                const SizedBox(height: 20),
                if (_businessVerifiedUntil != null && !_editingBusiness) ...[
                  Text('공식 사업자 확인: ${_name.text}\n${_address.text}'),
                  TextButton(
                    onPressed: () => setState(() {
                      _editingBusiness = true;
                      _businessVerifiedUntil = null;
                    }),
                    child: const Text('사업자 정보 다시 확인'),
                  ),
                ] else
                  StaffBusinessVerification(
                    repository: widget.repository is StaffBusinessVerifier
                        ? widget.repository as StaffBusinessVerifier
                        : null,
                    email: widget.email,
                    initialPharmacyName: _name.text,
                    initialAddress: _address.text,
                    onChanged: (expires, name, address, number) {
                      if (mounted) {
                        setState(() {
                          _businessVerifiedUntil = expires;
                          _name.text = name;
                          _address.text = address;
                        });
                      }
                    },
                  ),
                TextField(
                  controller: _applicant,
                  enabled: !_busy,
                  maxLength: 80,
                  decoration: const InputDecoration(labelText: '면허에 기재된 이름'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  enabled: !_busy,
                  decoration: const InputDecoration(labelText: '연락처', hintText: '010-0000-0000'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _birth,
                  readOnly: true,
                  enabled: !_busy,
                  decoration: InputDecoration(
                    labelText: '생년월일 (선택)',
                    suffixIcon: _birth.text.isEmpty
                        ? const Icon(Icons.calendar_today_outlined)
                        : IconButton(
                            tooltip: '생년월일 지우기',
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                    _birth.clear();
                                    _birthConsent = false;
                                  }),
                            icon: const Icon(Icons.close),
                          ),
                  ),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime(2000),
                      firstDate: DateTime(1900),
                      lastDate: DateTime.now(),
                    );
                    if (mounted && date != null) {
                      setState(() => _birth.text = date.toIso8601String().substring(0, 10));
                    }
                  },
                ),
                if (_birth.text.isNotEmpty)
                  CheckboxListTile(
                    value: _birthConsent,
                    onChanged: _busy ? null : (v) => setState(() => _birthConsent = v == true),
                    title: const Text('생년월일 수집·본인 대조에 동의합니다 (선택)'),
                  ),

                const SizedBox(height: 16),
                TextField(
                  controller: _number,
                  maxLength: 30,
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: '약사면허 번호'),
                ),
                const Text(
                  '면허 증빙은 이름·면허종별·번호·발급 정보를 남겨 주세요. 주민등록번호·집 주소 등 불필요한 개인정보는 가려 주세요. 소속 자료는 재직증명서 또는 개설등록증 등 이름과 해당 약국을 확인할 수 있는 자료입니다.',
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _attach('license'),
                  icon: Icon(_licensePath == null ? Icons.upload_file : Icons.check_circle),
                  label: Text(_licensePath == null ? '면허 증빙 사진 첨부' : '면허 증빙 첨부됨 · 변경'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _attach('affiliation'),
                  icon: Icon(_affiliationPath == null ? Icons.upload_file : Icons.check_circle),
                  label: Text(_affiliationPath == null ? '약국 소속 자료 첨부' : '소속 자료 첨부됨 · 변경'),
                ),
                const Text('JPG/PNG, 각 5MB 이하. 파일은 비공개로 보관하고 지정된 검토자만 확인합니다.'),
                const Text(
                  '목적: 담당자 자격·약국 소속 확인. 번호는 암호화 보관하고 화면에는 뒤 네 자리만 표시합니다. 검토 완료·신청 철회 시 삭제 요청할 수 있으며 계정 삭제 시 함께 삭제됩니다. 동의를 거부하면 담당자 신청을 접수할 수 없습니다.',
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _consent,
                  onChanged: _busy ? null : (v) => setState(() => _consent = v ?? false),
                  title: const Text('[필수] 담당자 확인을 위한 증빙 수집에 동의합니다'),
                ),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(_busy ? '접수 중…' : '담당자 확인 신청'),
                ),
              ],
              if (_error != null) Text(_error!),
              const SizedBox(height: 16),
              TextButton(onPressed: widget.onPatientMode, child: const Text('일반 사용자 화면으로 이동')),
              TextButton(onPressed: widget.onSignOut, child: const Text('로그아웃')),
            ],
          ),
        ),
      ),
    );
  }
}
