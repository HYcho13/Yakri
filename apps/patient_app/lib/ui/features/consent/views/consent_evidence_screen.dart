import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:yakri_patient/data/repositories/consent_evidence_repository.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/features/onboarding/widgets/consent_signature_pad.dart';

class ConsentEvidenceScreen extends StatefulWidget {
  const ConsentEvidenceScreen({
    required this.repository,
    required this.manifest,
    required this.onCompleted,
    super.key,
  });
  final ConsentEvidenceRepository repository;
  final ConsentManifest manifest;
  final VoidCallback onCompleted;
  @override
  State<ConsentEvidenceScreen> createState() => _ConsentEvidenceScreenState();
}

class _ConsentEvidenceScreenState extends State<ConsentEvidenceScreen> with WidgetsBindingObserver {
  final _signature = ConsentSignatureController();
  var _requestId = const Uuid().v4();
  bool _terms = false, _privacy = false, _storage = false, _signed = false, _busy = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _signature.clear();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _signature.dispose();
    super.dispose();
  }

  bool get _canSubmit => _terms && _privacy && (!_storage || _signed) && !_busy;
  Future<void> _save() async {
    if (!_canSubmit) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final png = _storage ? await _signature.toPng() : null;
      await widget.repository.save(
        requestId: _requestId,
        manifest: widget.manifest,
        acceptedTerms: _terms,
        acceptedPrivacy: _privacy,
        acceptedStorage: _storage,
        png: png,
      );
      if (mounted) {
        _signature.clear();
        widget.onCompleted();
      }
    } on ConsentEvidenceException catch (error) {
      if (mounted) setState(() => _error = error.code);
    } catch (_) {
      if (mounted) setState(() => _error = 'evidence_unavailable');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _document(ConsentDocument doc) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: YakriAppBar(context: context, title: Text(doc.title)),
          body: SafeArea(
            child: AdaptiveBody(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 24),
                children: [
                  Text(
                    '${doc.title} · ${doc.version}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  SelectableText(doc.body, style: const TextStyle(height: 1.7)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final en = Localizations.localeOf(context).languageCode == 'en';
    return Scaffold(
      key: const Key('consent-evidence-screen'),
      appBar: YakriAppBar(context: context, title: Text(en ? 'Consent record' : '동의 기록 보관')),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            children: [
              Text(
                en ? 'Review and confirm' : '내용을 확인하고 동의해 주세요',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                en
                    ? 'Your document versions, choices and server receipt time are linked to your signed-in account. Storing a handwritten signature is optional.'
                    : '표시한 문서·동의 선택·서버 접수 시각을 로그인한 본인 계정에 연결합니다. 자필 서명 원본 보관은 선택입니다.',
              ),
              const SizedBox(height: 20),
              for (final doc in widget.manifest.documents)
                OutlinedButton(
                  onPressed: _busy ? null : () => _document(doc),
                  child: Text('${doc.title} · ${doc.version}${en ? ' (Korean)' : ''}'),
                ),
              CheckboxListTile(
                key: const Key('evidence-terms'),
                contentPadding: EdgeInsets.zero,
                value: _terms,
                onChanged: _busy
                    ? null
                    : (v) => setState(() {
                        _terms = v ?? false;
                        _requestId = const Uuid().v4();
                      }),
                title: Text(
                  en ? 'I agree to the Terms of Service (required)' : '서비스 이용약관에 동의합니다 (필수)',
                ),
              ),
              CheckboxListTile(
                key: const Key('evidence-privacy'),
                contentPadding: EdgeInsets.zero,
                value: _privacy,
                onChanged: _busy
                    ? null
                    : (v) => setState(() {
                        _privacy = v ?? false;
                        _requestId = const Uuid().v4();
                      }),
                title: Text(
                  en
                      ? 'I reviewed and agree to the stated privacy handling (required)'
                      : '개인정보 처리방침을 확인하고 명시된 처리에 동의합니다 (필수)',
                ),
              ),
              const Divider(),
              Text(
                en ? 'Optional signature storage' : '선택적 서명 원본 보관',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                en
                    ? 'If selected, your PNG signature is kept privately with your account for consent confirmation and dispute-reference purposes. Only you and designated administrators with an access reason can view it. It is kept while your account exists, removed on your signature-deletion request, and deleted with your account. Declining does not prevent use. No pressure, speed, location or IP is collected.'
                    : '선택하면 PNG 서명 원본을 동의 의사 확인·분쟁 대응 참고 목적으로 계정과 함께 비공개 보관합니다. 본인과 사유를 남긴 지정 관리자만 확인합니다. 계정 유지 중 보관하고 원본 삭제 요청 시 이미지를 삭제하며 계정 삭제 시 연결 기록도 삭제합니다. 거부해도 이용할 수 있습니다. 필압·속도·위치·IP는 수집하지 않습니다.',
                style: const TextStyle(height: 1.6),
              ),
              CheckboxListTile(
                key: const Key('evidence-storage'),
                contentPadding: EdgeInsets.zero,
                value: _storage,
                onChanged: _busy
                    ? null
                    : (v) {
                        setState(() {
                          _storage = v ?? false;
                          _requestId = const Uuid().v4();
                        });
                        if (!_storage) _signature.clear();
                      },
                title: Text(
                  en
                      ? 'I agree to private storage of my signature (optional)'
                      : '서명 원본의 비공개 보관에 동의합니다 (선택)',
                ),
              ),
              if (_storage)
                AbsorbPointer(
                  absorbing: _busy,
                  child: ConsentSignaturePad(
                    controller: _signature,
                    onChanged: (valid) {
                      if (mounted) {
                        setState(() {
                          _signed = valid;
                          if (!_busy) _requestId = const Uuid().v4();
                        });
                      }
                    },
                  ),
                ),
              if (_storage)
                TextButton(
                  key: const Key('evidence-without-signature'),
                  onPressed: _busy
                      ? null
                      : () {
                          setState(() => _storage = false);
                          _signature.clear();
                        },
                  child: Text(en ? 'Continue without storing a signature' : '서명 원본 없이 동의 기록만 남기기'),
                ),
              if (_error != null)
                Semantics(
                  liveRegion: true,
                  child: Column(
                    children: [
                      Text(
                        _error == 'document_changed'
                            ? (en
                                  ? 'The documents changed. Reopen this page to review them again.'
                                  : '문서가 변경됐어요. 화면을 다시 열어 새 문서를 확인해 주세요.')
                            : (en
                                  ? 'Could not save. Check your connection and try again.'
                                  : '저장하지 못했어요. 연결을 확인하고 다시 시도해 주세요.'),
                      ),
                      if (_error == 'document_changed')
                        TextButton(
                          onPressed: widget.onCompleted,
                          child: Text(en ? 'Reload documents' : '새 문서 확인'),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('evidence-save'),
                onPressed: _canSubmit ? _save : null,
                child: Text(
                  _busy
                      ? (en ? 'Saving…' : '보관 중…')
                      : _storage
                      ? (en ? 'Agree and store signature' : '동의하고 서명 원본 보관')
                      : (en ? 'Agree without a signature' : '서명 없이 동의 기록 보관'),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
