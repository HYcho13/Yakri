import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:yakri_patient/data/repositories/consent_evidence_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/consent/views/consent_evidence_screen.dart';
import 'package:yakri_patient/ui/features/consent/views/consent_evidence_gate.dart';
import 'package:yakri_patient/ui/features/consent/views/consent_evidence_history_screen.dart';
import 'package:yakri_patient/ui/features/onboarding/widgets/consent_signature_pad.dart';

class _Evidence implements ConsentEvidenceRepository {
  final manifestValue = ConsentManifest(
    hash: 'a' * 64,
    documents: const [
      ConsentDocument(type: 'service_terms', version: 'v1', title: '약관', body: '테스트 약관 원문'),
      ConsentDocument(type: 'privacy_policy', version: 'v1', title: '개인정보', body: '테스트 처리 안내'),
      ConsentDocument(
        type: 'signature_storage_notice',
        version: 'v1',
        title: '원본 보관',
        body: '테스트 선택 보관 안내',
      ),
    ],
  );
  final calls = <String>[];
  final storageChoices = <bool>[];
  final images = <Uint8List?>[];
  bool fail = false;
  List<ConsentReceipt> receipts = [];
  ConsentReceipt receipt(bool stored) => ConsentReceipt(
    id: 'receipt-1',
    documentHash: manifestValue.hash,
    method: stored ? 'handwritten' : 'consent_only',
    receivedAt: DateTime.utc(2026, 10, 12),
  );
  @override
  Future<ConsentManifest> manifest() async => manifestValue;
  @override
  Future<List<ConsentReceipt>> list() async => receipts;
  @override
  Future<ConsentReceipt> save({
    required String requestId,
    required ConsentManifest manifest,
    required bool acceptedTerms,
    required bool acceptedPrivacy,
    required bool acceptedStorage,
    Uint8List? png,
  }) async {
    calls.add(requestId);
    storageChoices.add(acceptedStorage);
    images.add(png);
    if (fail) throw const ConsentEvidenceException('evidence_unavailable');
    final r = receipt(acceptedStorage);
    receipts = [r];
    return r;
  }

  @override
  Future<ConsentProof> read(String receiptId) async => ConsentProof(receipts.first, null);
  @override
  Future<void> deleteSignature(String receiptId) async {
    receipts = [
      ConsentReceipt(
        id: receiptId,
        documentHash: manifestValue.hash,
        method: 'handwritten',
        receivedAt: DateTime.utc(2026, 10, 12),
        deletedAt: DateTime.utc(2026, 10, 13),
      ),
    ];
  }
}

Widget _app(Widget child) => MaterialApp(
  theme: YakriTheme.light,
  locale: const Locale('ko'),
  supportedLocales: const [Locale('ko')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: child,
);
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 5000));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      finder,
      150,
      scrollable: find.byType(Scrollable).last,
      maxScrolls: 80,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await _reveal(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('storage is opt-in; consent-only creates a server receipt without PNG', (
    tester,
  ) async {
    final repo = _Evidence();
    var done = false;
    await tester.pumpWidget(
      _app(
        ConsentEvidenceScreen(
          repository: repo,
          manifest: repo.manifestValue,
          onCompleted: () => done = true,
        ),
      ),
    );
    expect(find.byKey(const Key('consent-signature-pad')), findsNothing);
    await _tap(tester, 'evidence-terms');
    await _tap(tester, 'evidence-privacy');
    await _tap(tester, 'evidence-save');
    expect(done, isTrue);
    expect(repo.storageChoices, [false]);
    expect(repo.images, [null]);
  });
  testWidgets('explicit storage choice sends the rendered PNG and completes after server success', (
    tester,
  ) async {
    final repo = _Evidence();
    var completed = false;
    await tester.pumpWidget(
      _app(
        ConsentEvidenceScreen(
          repository: repo,
          manifest: repo.manifestValue,
          onCompleted: () => completed = true,
        ),
      ),
    );
    await _tap(tester, 'evidence-terms');
    await _tap(tester, 'evidence-privacy');
    await _tap(tester, 'evidence-storage');
    final pad = find.byKey(const Key('consent-signature-pad'));
    await _reveal(tester, pad);
    await tester.drag(pad, const Offset(90, 20));
    await tester.pump();
    final save = find.byKey(const Key('evidence-save'));
    await _reveal(tester, save);
    await tester.runAsync(() async {
      await tester.tap(save);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    expect(completed, isTrue);
    expect(repo.storageChoices, [true]);
    expect(repo.images.single!.take(8).toList(), [137, 80, 78, 71, 13, 10, 26, 10]);
  });
  testWidgets('signature choice requires drawing, clears on lifecycle change and can be declined', (
    tester,
  ) async {
    final repo = _Evidence();
    await tester.pumpWidget(
      _app(
        ConsentEvidenceScreen(repository: repo, manifest: repo.manifestValue, onCompleted: () {}),
      ),
    );
    await _tap(tester, 'evidence-terms');
    await _tap(tester, 'evidence-privacy');
    await _tap(tester, 'evidence-storage');
    await _reveal(tester, find.byKey(const Key('evidence-save')));
    expect(tester.widget<FilledButton>(find.byKey(const Key('evidence-save'))).onPressed, isNull);
    final pad = find.byKey(const Key('consent-signature-pad'));
    await _reveal(tester, pad);
    await tester.drag(pad, const Offset(80, 10));
    await tester.pump();
    await _reveal(tester, find.byKey(const Key('evidence-save')));
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('evidence-save'))).onPressed,
      isNotNull,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(tester.widget<FilledButton>(find.byKey(const Key('evidence-save'))).onPressed, isNull);
    await _tap(tester, 'evidence-without-signature');
    await _tap(tester, 'evidence-save');
    expect(repo.images.single, isNull);
  });
  testWidgets('unchanged failed submission retries with the same request ID', (tester) async {
    final repo = _Evidence()..fail = true;
    var done = false;
    await tester.pumpWidget(
      _app(
        ConsentEvidenceScreen(
          repository: repo,
          manifest: repo.manifestValue,
          onCompleted: () => done = true,
        ),
      ),
    );
    await _tap(tester, 'evidence-terms');
    await _tap(tester, 'evidence-privacy');
    await _tap(tester, 'evidence-save');
    expect(done, isFalse);
    repo.fail = false;
    await _tap(tester, 'evidence-save');
    expect(done, isTrue);
    expect(repo.calls.length, 2);
    expect(repo.calls[0], repo.calls[1]);
  });
  testWidgets('PNG export has fixed dimensions and no image is produced for an empty pad', (
    tester,
  ) async {
    final controller = ConsentSignatureController();
    addTearDown(controller.dispose);
    expect(controller.toPng(), throwsStateError);
    controller.start(const Offset(10, 50), const Size(320, 180));
    controller.add(const Offset(120, 80), const Size(320, 180));
    controller.finish();
    final png = await tester.runAsync(controller.toPng);
    expect(png!.take(8).toList(), [137, 80, 78, 71, 13, 10, 26, 10]);
    final bytes = ByteData.sublistView(png);
    expect(bytes.getUint32(16), 640);
    expect(bytes.getUint32(20), 240);
    controller.clear();
    expect(controller.hasSignature, isFalse);
  });
  testWidgets('current server receipt unlocks home and missing receipt asks for confirmation', (
    tester,
  ) async {
    final repo = _Evidence();
    await tester.pumpWidget(_app(ConsentEvidenceGate(repository: repo, child: const Text('home'))));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('consent-evidence-screen')), findsOneWidget);
    await _tap(tester, 'evidence-terms');
    await _tap(tester, 'evidence-privacy');
    await _tap(tester, 'evidence-save');
    expect(repo.calls, isNotEmpty);
    expect(repo.receipts.single.documentHash, repo.manifestValue.hash);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
  testWidgets('owner can delete the signature while retaining consent history', (tester) async {
    final repo = _Evidence();
    repo.receipts = [repo.receipt(true)];
    await tester.pumpWidget(_app(ConsentEvidenceHistoryScreen(repository: repo)));
    await tester.pumpAndSettle();
    await _reveal(tester, find.text('서명 원본 삭제'));
    await tester.tap(find.text('서명 원본 삭제'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '서명 원본 삭제'));
    await tester.pumpAndSettle();
    expect(repo.receipts.single.deletedAt, isNotNull);
    expect(find.text('서명 원본 삭제됨'), findsOneWidget);
  });
  testWidgets('small screen with large text can reach the signature submit button', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _Evidence();
    await tester.pumpWidget(
      _app(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: ConsentEvidenceScreen(
            repository: repo,
            manifest: repo.manifestValue,
            onCompleted: () {},
          ),
        ),
      ),
    );
    await _reveal(tester, find.byKey(const Key('evidence-save')));
    expect(tester.takeException(), isNull);
  });
}
