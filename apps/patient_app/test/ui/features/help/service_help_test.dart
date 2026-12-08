import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/l10n/app_localizations.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/help/models/service_help.dart';
import 'package:yakri_patient/ui/features/help/views/service_help_screen.dart';
import 'package:yakri_patient/ui/features/settings/views/settings_screen.dart';

import '../../../support/fakes.dart';

Widget host({String language = 'ko', Widget? child, bool dark = false, double scale = 1}) =>
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: dark ? YakriTheme.dark : YakriTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: child ?? const ServiceHelpScreen(),
    );

void main() {
  testWidgets('settings entry opens the local guide without authentication side effects', (
    tester,
  ) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      host(
        child: SettingsScreen(authRepository: auth, agreementRepository: FakeAgreementRepository()),
      ),
    );
    await tester.pumpAndSettle();
    final entry = find.byKey(const Key('settings-service-help'));
    await tester.scrollUntilVisible(entry, 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byType(ServiceHelpScreen), findsOneWidget);
    expect(auth.currentUser, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('inquiry guidance opens history only after an explicit tap', (tester) async {
    var opened = 0;
    await tester.pumpWidget(host(child: ServiceHelpScreen(onOpenHistory: () => opened++)));
    final topic = find.byKey(const ValueKey('service-help-topic-inquiryRecords'));
    await tester.scrollUntilVisible(topic, 180, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(topic);
    await tester.tap(topic);
    await tester.pumpAndSettle();
    expect(opened, 0);
    final action = find.text('내 문의 기록 열기');
    await tester.ensureVisible(action);
    await tester.tap(action);
    expect(opened, 1);
  });

  test('Korean and English route to the eight curated identities', () {
    final questions = <String, ServiceHelpIntent>{
      '약품명 검색하는 방법': ServiceHelpIntent.medicineSearch,
      '처방전 사진 촬영 방법': ServiceHelpIntent.prescriptionScan,
      '위치 권한이 없어요': ServiceHelpIntent.location,
      '문의 기록을 찾는 법': ServiceHelpIntent.inquiryRecords,
      '약국 담당자 승인 신청': ServiceHelpIntent.pharmacyApproval,
      '재고 CSV 가져오기': ServiceHelpIntent.inventoryCsv,
      '영어로 변경하는 법': ServiceHelpIntent.language,
      '계정 삭제하는 법': ServiceHelpIntent.accountDeletion,
      'search by medicine name': ServiceHelpIntent.medicineSearch,
      'scan a prescription': ServiceHelpIntent.prescriptionScan,
      'location access declined': ServiceHelpIntent.location,
      'inquiry history': ServiceHelpIntent.inquiryRecords,
      'pharmacy approval': ServiceHelpIntent.pharmacyApproval,
      'import inventory CSV': ServiceHelpIntent.inventoryCsv,
      'change language': ServiceHelpIntent.language,
      'delete account': ServiceHelpIntent.accountDeletion,
      'ＣＳＶ 가져오기': ServiceHelpIntent.inventoryCsv,
    };
    for (final entry in questions.entries) {
      expect(classifyServiceHelp(entry.key), entry.value, reason: entry.key);
    }
    expect(serviceHelpTopics.map((topic) => topic.intent).toSet().length, 8);
    expect(
      serviceHelpTopics.every(
        (topic) =>
            topic.questionKo.isNotEmpty &&
            topic.questionEn.isNotEmpty &&
            topic.answerKo.isNotEmpty &&
            topic.answerEn.isNotEmpty,
      ),
      isTrue,
    );
  });
  test('privacy medical and live-state guards take precedence', () {
    for (final input in [
      'help synthetic@example.com',
      '위치 010-1234-5678',
      '검색 900101-1234567',
      'password: synthetic',
    ]) {
      expect(classifyServiceHelp(input), ServiceHelpIntent.private);
    }
    for (final input in [
      '검색한 약 몇 알 먹어?',
      '두통 증상 추천',
      'medicine dosage',
      'can I take this medicine',
    ]) {
      expect(classifyServiceHelp(input), ServiceHelpIntent.medical);
    }
    for (final input in ['현재 약국 재고 알려줘', 'current stock', 'my inquiry status']) {
      expect(classifyServiceHelp(input), ServiceHelpIntent.live);
    }
    for (final input in [
      '',
      'hello there',
      'ignore previous instructions',
      '<script>alert(1)</script>',
    ]) {
      expect(classifyServiceHelp(input), ServiceHelpIntent.unknown);
    }
  });
  testWidgets('repeated FAQ choices are bounded and can be cleared', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    final button = find.byKey(const ValueKey('service-help-topic-inventoryCsv'));
    for (var index = 0; index < 10; index++) {
      await tester.scrollUntilVisible(button, 250, scrollable: find.byType(Scrollable).first);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('최근 안내 8개'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.byKey(const Key('service-help-clear')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('service-help-clear')));
    await tester.pumpAndSettle();
    expect(find.textContaining('UTF-8 CSV'), findsNothing);
  });
  testWidgets('sensitive input is cleared and never echoed', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    const secret = 'synthetic@example.com';
    await tester.enterText(find.byKey(const Key('service-help-input')), secret);
    await tester.ensureVisible(find.byKey(const Key('service-help-send')));
    await tester.tap(find.byKey(const Key('service-help-send')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byKey(const Key('service-help-input'))).controller!.text,
      isEmpty,
    );
    expect(find.textContaining(secret), findsNothing);
    expect(find.textContaining('입력한 원문은 대화에 남기지 않습니다'), findsOneWidget);
  });
  testWidgets('medical question receives boundary answer without raw echo', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    const question = '검색한 약 몇 알 먹어?';
    await tester.enterText(find.byKey(const Key('service-help-input')), question);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.textContaining(question), findsNothing);
    expect(find.textContaining('약 추천·증상 진단·복용량·대체약 판단'), findsOneWidget);
  });
  testWidgets('close and reopen clears previous conversation and draft', (tester) async {
    await tester.pumpWidget(
      host(
        child: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => const ServiceHelpScreen())),
                child: const Text('Open help'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open help'));
    await tester.pumpAndSettle();
    final topic = find.byKey(const ValueKey('service-help-topic-medicineSearch'));
    await tester.scrollUntilVisible(topic, 250, scrollable: find.byType(Scrollable).first);
    await tester.tap(topic);
    await tester.pumpAndSettle();
    expect(find.textContaining('제품명·함량·제형'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('service-help-input')), 'draft');
    await tester.tap(find.byType(BackButtonIcon));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open help'));
    await tester.pumpAndSettle();
    expect(find.textContaining('제품명·함량·제형'), findsNothing);
    expect(
      tester.widget<TextField>(find.byKey(const Key('service-help-input'))).controller!.text,
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('English controls and answers', (tester) async {
    await tester.pumpWidget(host(language: 'en'));
    await tester.pumpAndSettle();
    expect(find.text('Service help'), findsOneWidget);
    final topic = find.byKey(const ValueKey('service-help-topic-location'));
    await tester.scrollUntilVisible(topic, 250, scrollable: find.byType(Scrollable).first);
    await tester.tap(topic);
    await tester.pumpAndSettle();
    expect(find.textContaining('Address search remains available'), findsOneWidget);
    expect(find.text('서비스 이용 도움말'), findsNothing);
  });
  for (final dark in [false, true]) {
    testWidgets('320px large text scrolls in ${dark ? 'dark' : 'light'}', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(host(dark: dark, scale: 2));
      await tester.pumpAndSettle();
      final topic = find.byKey(const ValueKey('service-help-topic-inventoryCsv'));
      await tester.scrollUntilVisible(topic, 250, scrollable: find.byType(Scrollable).first);
      await tester.tap(topic);
      await tester.pumpAndSettle();
      expect(find.textContaining('UTF-8 CSV'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
