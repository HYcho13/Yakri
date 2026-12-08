import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/domain/models/auth_user.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';

import 'counter_live_session.dart';
import 'counter_shadow_repository.dart';

class LiveCounterAccess extends StatefulWidget {
  const LiveCounterAccess({
    required this.auth,
    required this.staff,
    this.authorizedWorkspace,
    this.shadow,
    super.key,
  });

  final AuthRepository auth;
  final StaffAccountRepository staff;
  final CounterShadowRepository? shadow;
  final Widget Function(CounterLiveSession session)? authorizedWorkspace;

  @override
  State<LiveCounterAccess> createState() => _LiveCounterAccessState();
}

class _LiveCounterAccessState extends State<LiveCounterAccess> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _authorizedUserId;
  CounterLiveSession? _session;
  String? _message;
  bool _busy = false;

  @override
  void dispose() {
    _session?.close();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_busy || _email.text.trim().isEmpty || _password.text.isEmpty) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    // Capture the value for auth, then clear the shared terminal's text field.
    final password = _password.text;
    _password.clear();
    try {
      final result = await widget.auth.signIn(email: _email.text.trim(), password: password);
      final access = await widget.staff.accountContext();
      if (!access.canRespond ||
          !result.user.emailConfirmed ||
          widget.auth.currentUser?.id != result.user.id) {
        if (widget.auth.currentUser?.id == result.user.id) await widget.auth.signOut();
        if (mounted) setState(() => _message = '문의에 응답할 수 있는 약국 담당자 권한이 필요해요.');
        return;
      }
      if (!mounted) {
        if (widget.auth.currentUser?.id == result.user.id) await widget.auth.signOut();
        return;
      }
      setState(() {
        _authorizedUserId = result.user.id;
        _session = CounterLiveSession(
          widget.auth,
          widget.staff,
          result.user.id,
          _releaseSession,
          shadow: widget.shadow,
        );
        _email.clear();
      });
    } catch (_) {
      if (mounted) setState(() => _message = '로그인과 약국 권한을 확인하지 못했어요. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _releaseSession() async {
    setState(() {
      _session?.close();
      _session = null;
      _authorizedUserId = null;
      _busy = true;
      _message = null;
    });
    try {
      await widget.auth.signOut();
    } catch (_) {
      if (mounted) setState(() => _message = '로그아웃을 확인하지 못했어요. 다시 시도해 주세요.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    if (_busy) return;
    await _releaseSession();
    if (mounted && widget.auth.currentUser == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<AuthUser?>(
    stream: widget.auth.authStateChanges,
    initialData: widget.auth.currentUser,
    builder: (context, snapshot) {
      final user = widget.auth.currentUser;
      final allowed = user != null && user.id == _authorizedUserId;
      return PopScope<void>(
        canPop: !_busy && user == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !_busy) _leave();
        },
        child: allowed
            ? (widget.authorizedWorkspace?.call(_session!) ??
                  StaffWorkspaceScreen(
                    key: ValueKey(user.id),
                    repository: widget.staff,
                    onSignOut: _releaseSession,
                    onPatientMode: _leave,
                  ))
            : _login(context, sessionPresent: user != null),
      );
    },
  );

  Widget _login(BuildContext context, {required bool sessionPresent}) => Scaffold(
    appBar: AppBar(title: const Text('약국 담당자 업무')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Text('담당자 로그인', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              if (sessionPresent && !_busy) ...[
                const Text('새로 로그인하려면 남아 있는 세션을 먼저 종료해 주세요.'),
                FilledButton(onPressed: _releaseSession, child: const Text('세션 종료')),
              ] else ...[
                TextField(
                  controller: _email,
                  enabled: !_busy,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.username],
                  decoration: const InputDecoration(labelText: '이메일'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  enabled: !_busy,
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: '비밀번호'),
                  onSubmitted: _busy ? null : (_) => _signIn(),
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: _busy ? null : _signIn, child: const Text('로그인')),
              ],
              if (_busy) const LinearProgressIndicator(),
              if (_message != null) ...[const SizedBox(height: 12), Text(_message!)],
            ],
          ),
        ),
      ),
    ),
  );
}
