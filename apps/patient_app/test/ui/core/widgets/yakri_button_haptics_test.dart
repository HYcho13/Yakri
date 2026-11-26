import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/symptom_search_repository.dart';
import 'package:yakri_patient/ui/core/interaction/yakri_button_haptics.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_app_bar.dart';
import 'package:yakri_patient/ui/features/home/views/home_screen.dart';

import '../../../support/fakes.dart';

void main() {
  final calls = <String>[];
  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') calls.add(call.arguments as String);
        return null;
      },
    );
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });

  testWidgets('enabled buttons click once; disabled, input and scrolling stay silent', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Scaffold(
          body: ListView(
            children: [
              FilledButton(
                onPressed: YakriButtonHaptics.tap(() => presses++),
                child: const Text('실행'),
              ),
              IconButton(
                onPressed: YakriButtonHaptics.tap(() => presses++),
                icon: const Icon(Icons.add),
              ),
              FilledButton(onPressed: YakriButtonHaptics.tap(null), child: const Text('비활성')),
              ChoiceChip(
                label: const Text('선택'),
                selected: false,
                onSelected: YakriButtonHaptics.selection((bool value) => presses++),
              ),
              const TextField(),
              const SizedBox(height: 1500),
            ],
          ),
        ),
      ),
    );
    for (final target in [find.text('실행'), find.byIcon(Icons.add), find.text('선택')]) {
      calls.clear();
      await tester.tap(target);
      await tester.pump();
      expect(calls, ['HapticFeedbackType.selectionClick']);
    }
    expect(presses, 3);
    calls.clear();
    await tester.tap(find.text('비활성'));
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), '입력');
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    expect(calls, isEmpty);
    expect(presses, 3);
  });

  testWidgets('real home entry and dock each emit the same single click', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: HomeScreen(
          authRepository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
          symptomSearchRepository: const UnavailableSymptomSearchRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('nearby-pharmacies-button')));
    await tester.tap(find.byKey(const Key('nearby-pharmacies-button')));
    await tester.pumpAndSettle();
    expect(calls, ['HapticFeedbackType.selectionClick']);
    await tester.pageBack();
    await tester.pumpAndSettle();
    calls.clear();
    await tester.tap(find.byKey(const Key('home-settings-button')));
    await tester.pumpAndSettle();
    expect(calls, ['HapticFeedbackType.selectionClick']);
  });

  testWidgets('implied app bar back button clicks once and pops', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => Scaffold(
                    appBar: YakriAppBar(context: context, title: const Text('상세')),
                  ),
                ),
              ),
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    calls.clear();
    await tester.tap(find.byType(BackButtonIcon));
    await tester.pumpAndSettle();
    expect(calls, ['HapticFeedbackType.selectionClick']);
    expect(find.text('상세'), findsNothing);
  });
}
