import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';

class StaffBusinessVerification extends StatefulWidget {
  const StaffBusinessVerification({
    required this.repository,
    required this.email,
    required this.onChanged,
    this.initialPharmacyName = '',
    this.initialAddress = '',
    super.key,
  });
  final StaffBusinessVerifier? repository;
  final String email;
  final void Function(DateTime? expires, String name, String address, String businessNumber)
  onChanged;
  final String initialPharmacyName, initialAddress;
  @override
  State<StaffBusinessVerification> createState() => _StaffBusinessVerificationState();
}

class _StaffBusinessVerificationState extends State<StaffBusinessVerification> {
  late final _name = TextEditingController(text: widget.initialPharmacyName),
      _address = TextEditingController(text: widget.initialAddress);
  final _number = TextEditingController(),
      _representative = TextEditingController(),
      _opened = TextEditingController();
  bool _consent = false, _busy = false;
  DateTime? _expires;
  Timer? _expiryTimer;
  String? _error;
  String get _signature => jsonEncode([
    widget.email,
    _name.text,
    _address.text,
    _number.text,
    _representative.text,
    _opened.text,
    _consent,
  ]);
  void _invalidate() {
    _expiryTimer?.cancel();
    setState(() {
      _expires = null;
      _error = null;
    });
    widget.onChanged(null, _name.text, _address.text, _number.text);
  }

  @override
  void didUpdateWidget(covariant StaffBusinessVerification oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.email != widget.email) {
      _expiryTimer?.cancel();
      _expires = null;
      _error = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onChanged(null, _name.text, _address.text, _number.text);
      });
    }
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    for (final c in [_name, _address, _number, _representative, _opened]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _verify() async {
    final repository = widget.repository;
    if (_busy || repository == null) return;
    if (!_consent ||
        !RegExp(r'^\d{10}$').hasMatch(_number.text.replaceAll(RegExp('[- ]'), '')) ||
        !RegExp(r'^\d{8}$').hasMatch(_opened.text.replaceAll('-', '')) ||
        _representative.text.trim().isEmpty ||
        _name.text.trim().isEmpty ||
        _address.text.trim().isEmpty ||
        widget.email.trim().isEmpty) {
      setState(() => _error = '이메일과 사업자등록증 정보·조회 동의를 모두 입력해 주세요.');
      return;
    }
    FocusScope.of(context).unfocus();
    final signature = _signature;
    setState(() {
      _busy = true;
      _expires = null;
      _error = null;
    });
    widget.onChanged(null, _name.text, _address.text, _number.text);
    try {
      final expires = await repository.verifyBusiness(
        email: widget.email,
        pharmacyName: _name.text,
        address: _address.text,
        businessNumber: _number.text,
        representativeName: _representative.text,
        openedOn: _opened.text,
        consent: _consent,
      );
      if (!mounted || signature != _signature) return;
      if (!expires.isAfter(DateTime.now())) {
        throw const InquiryRepositoryException('확인 유효시간이 지났어요. 다시 조회해 주세요.');
      }
      setState(() => _expires = expires);
      _expiryTimer?.cancel();
      _expiryTimer = Timer(expires.difference(DateTime.now()), () {
        if (!mounted) return;
        setState(() {
          _expires = null;
          _error = '확인 유효시간이 지났어요. 공식 조회를 다시 해 주세요.';
        });
        widget.onChanged(null, _name.text, _address.text, _number.text);
      });
      widget.onChanged(expires, _name.text, _address.text, _number.text);
    } on InquiryRepositoryException catch (e) {
      if (mounted && signature == _signature) setState(() => _error = e.message);
    } catch (_) {
      if (mounted && signature == _signature) {
        setState(() => _error = '사업자 확인을 완료하지 못했어요. 다시 조회해 주세요.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('약국 사업자 확인', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      const Text('사업자등록증에 적힌 정보를 입력하세요. 국세청 진위·사업 상태와 공개 약국 정보를 확인해야 가입 신청을 진행할 수 있어요.'),
      for (final field in [
        (_name, '약국명', 'staff-business-name', false),
        (_address, '사업장 주소', 'staff-business-address', false),
        (_number, '사업자등록번호 (10자리)', 'staff-business-number', true),
        (_representative, '대표자명', 'staff-business-representative', false),
        (_opened, '개업일자 (YYYYMMDD)', 'staff-business-opened', true),
      ]) ...[
        const SizedBox(height: 12),
        TextField(
          key: ValueKey(field.$3),
          controller: field.$1,
          enabled: !_busy,
          keyboardType: field.$4 ? TextInputType.number : TextInputType.text,
          maxLength: field.$1 == _address
              ? 300
              : field.$1 == _number
              ? 12
              : field.$1 == _opened
              ? 10
              : 120,
          decoration: InputDecoration(labelText: field.$2),
          onChanged: (_) => _invalidate(),
        ),
      ],
      CheckboxListTile(
        key: const Key('staff-business-consent'),
        contentPadding: EdgeInsets.zero,
        value: _consent,
        onChanged: _busy
            ? null
            : (value) {
                _consent = value ?? false;
                _invalidate();
              },
        title: const Text('[필수] 사업자 확인을 위한 정보 수집·국세청 조회에 동의합니다.'),
      ),
      const Text('대표자명·개업일자는 조회 중에만 사용합니다. 확인용 번호·이메일은 암호화한 단기 기록으로 보관하며, 면허·소속은 별도 검토 후 승인합니다.'),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        key: const Key('verify-staff-business-button'),
        onPressed: _busy || widget.repository == null ? null : _verify,
        icon: _busy
            ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.verified_user_outlined),
        label: Text(_busy ? '공식 사업자 조회 중…' : '사업자 정보 확인'),
      ),
      if (_expires != null)
        const Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text('사업자 정보 일치 · 계속 사업 · 약국 등록 정보 확인\n약사 자격과 소속 승인은 별도 검토가 필요합니다.'),
        ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ),
      if (widget.repository == null) const Text('공식 조회 서비스 연결 전에는 약국 가입을 진행할 수 없습니다.'),
    ],
  );
}
