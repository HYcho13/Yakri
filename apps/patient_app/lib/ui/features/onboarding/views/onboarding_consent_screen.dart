import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/onboarding_repository.dart';
import 'package:yakri_patient/ui/core/legal_documents.g.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/views/legal_document_screen.dart';
import 'package:yakri_patient/ui/core/widgets/adaptive_body.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';

class OnboardingConsentScreen extends StatefulWidget {
  const OnboardingConsentScreen({required this.repository, required this.onCompleted, super.key});
  final OnboardingRepository repository;
  final VoidCallback onCompleted;
  @override
  State<OnboardingConsentScreen> createState() => _OnboardingConsentScreenState();
}

class _OnboardingConsentScreenState extends State<OnboardingConsentScreen> {
  bool _terms = false, _privacy = false, _busy = false;
  String? _error;
  bool get _canSubmit => _terms && _privacy && !_busy;
  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.markCompleted(
        consent: OnboardingConsent(
          termsVersion: legalTerms.version,
          privacyVersion: legalPrivacy.version,
          acceptedAt: DateTime.now().toUtc(),
          method: 'notice_confirmation',
        ),
      );
      if (mounted) widget.onCompleted();
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = Localizations.localeOf(context).languageCode == 'en'
              ? 'Could not save consent. Please try again.'
              : '동의 기록을 저장하지 못했어요. 다시 시도해 주세요.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open(LegalDocument document) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => LegalDocumentScreen(document: document)));
  @override
  Widget build(BuildContext context) {
    final en = Localizations.localeOf(context).languageCode == 'en';
    return Scaffold(
      key: const Key('onboarding-consent-screen'),
      appBar: YakriAppBar(context: context, title: Text(en ? 'Confirm your consent' : '이용 동의 확인')),
      body: SafeArea(
        child: AdaptiveBody(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            children: [
              Text(
                en ? 'Review before signing in' : '로그인 전 이용 안내를 확인해 주세요',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                en
                    ? 'Review the required documents below. Medication sync and location permissions are requested separately.'
                    : '아래 필수 문서를 확인해 주세요. 복용약 동기화와 위치 권한은 필요한 단계에서 별도로 선택합니다.',
                style: TextStyle(color: context.palette.textSecondary, height: 1.6),
              ),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: () => _open(LegalDocument.terms),
                child: Text(
                  en
                      ? 'Read Terms of Service · ${legalTerms.version} (Korean)'
                      : '서비스 이용약관 보기 · ${legalTerms.version}',
                ),
              ),
              CheckboxListTile(
                key: const Key('onboarding-consent-terms'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _terms,
                onChanged: _busy ? null : (v) => setState(() => _terms = v ?? false),
                title: Text(
                  en ? 'I agree to the Terms of Service (required)' : '서비스 이용약관에 동의합니다 (필수)',
                ),
              ),
              OutlinedButton(
                onPressed: () => _open(LegalDocument.privacy),
                child: Text(
                  en
                      ? 'Read Privacy Policy · ${legalPrivacy.version} (Korean)'
                      : '개인정보 처리방침 보기 · ${legalPrivacy.version}',
                ),
              ),
              CheckboxListTile(
                key: const Key('onboarding-consent-privacy'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _privacy,
                onChanged: _busy ? null : (v) => setState(() => _privacy = v ?? false),
                title: Text(
                  en
                      ? 'I have reviewed and agree to the stated privacy handling (required)'
                      : '개인정보 처리방침을 확인하고 명시된 처리에 동의합니다 (필수)',
                ),
              ),
              const SizedBox(height: 16),
              Text(
                en
                    ? 'After sign-in, you can choose whether to store a handwritten signature privately with your account. This first-run confirmation stays on your device.'
                    : '로그인 후 본인 계정에 서명 원본을 비공개로 보관할지 선택합니다. 이 첫 실행 확인은 기기에만 기록됩니다.',
                style: TextStyle(color: context.palette.textSecondary, height: 1.6),
              ),
              if (_error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('onboarding-consent-submit'),
                onPressed: _canSubmit ? _submit : null,
                child: Text(
                  _busy ? (en ? 'Saving…' : '저장 중…') : (en ? 'Agree and get started' : '동의하고 시작하기'),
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
