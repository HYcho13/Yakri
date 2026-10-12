import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:yakri_patient/data/repositories/onboarding_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/onboarding/views/onboarding_consent_screen.dart';
import 'package:yakri_patient/ui/features/onboarding/views/onboarding_screen.dart';

class _ReceiptRepository implements OnboardingRepository {
  OnboardingConsent? saved;
  bool fail = false;
  @override
  Future<bool> isCompleted() async => saved != null;
  @override
  Future<void> markCompleted({required OnboardingConsent consent}) async {
    if (fail) throw StateError('Test write failure');
    saved = consent;
  }
}

Future<void> _show(
  WidgetTester tester,
  _ReceiptRepository repository,
  VoidCallback completed,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: YakriTheme.light,
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: OnboardingConsentScreen(repository: repository, onCompleted: completed),
    ),
  );
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 5000));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      finder,
      150,
      scrollable: find.byType(Scrollable).last,
      maxScrolls: 60,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _check(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await _reveal(tester, finder);
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  testWidgets('skip tutorial opens consent instead of bypassing it', (tester) async {
    final repo = _ReceiptRepository();
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        locale: const Locale('ko'),
        supportedLocales: const [Locale('ko')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: OnboardingScreen(repository: repo, onCompleted: () => completed = true),
      ),
    );
    await tester.tap(find.byKey(const Key('onboarding-skip-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding-consent-screen')), findsOneWidget);
    expect(completed, isFalse);
    expect(repo.saved, isNull);
  });
  testWidgets(
    'pre-login confirmation records only notice metadata and never collects a signature',
    (tester) async {
      final repo = _ReceiptRepository();
      var completed = false;
      await _show(tester, repo, () => completed = true);
      expect(find.byKey(const Key('consent-signature-pad')), findsNothing);
      await _check(tester, 'onboarding-consent-terms');
      await _check(tester, 'onboarding-consent-privacy');
      await _check(tester, 'onboarding-consent-submit');
      await tester.pumpAndSettle();
      expect(completed, isTrue);
      expect(repo.saved?.method, 'notice_confirmation');
      expect(repo.saved!.toJson().keys.toSet(), {
        'terms_version',
        'privacy_version',
        'accepted_at',
        'method',
      });
    },
  );
  testWidgets('failed save retains consent screen and allows retry', (tester) async {
    final repo = _ReceiptRepository()..fail = true;
    var completed = false;
    await _show(tester, repo, () => completed = true);
    await _check(tester, 'onboarding-consent-terms');
    await _check(tester, 'onboarding-consent-privacy');
    await _check(tester, 'onboarding-consent-submit');
    await tester.pumpAndSettle();
    expect(completed, isFalse);
    expect(find.text('동의 기록을 저장하지 못했어요. 다시 시도해 주세요.'), findsOneWidget);
    repo.fail = false;
    await _check(tester, 'onboarding-consent-submit');
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(repo.saved?.method, 'notice_confirmation');
  });
  testWidgets('consent remains scrollable at narrow width with large text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        locale: const Locale('ko'),
        supportedLocales: const [Locale('ko')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: OnboardingConsentScreen(repository: _ReceiptRepository(), onCompleted: () {}),
        ),
      ),
    );
    await _reveal(tester, find.byKey(const Key('onboarding-consent-submit')));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
