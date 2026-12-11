import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_setup_screen.dart';

import '../../../../support/fakes.dart';

void main() {
  testWidgets('Selected long registered name wraps and preserves identity for inquiry', (
    tester,
  ) async {
    const raw = '타이레놀8시간이알서방정(아세트아미노펜)_(0.65g/1정)';
    final item = MedicineCatalogItem(
      productCode: 'LONG',
      displayName: raw,
      category: 'non_prescription',
      mappingConfidence: 'unverified',
      dataSource: 'test',
      dataSourceVersion: 'test',
      syncedAt: DateTime(2026),
      ingredientName: 'acetaminophen',
      strength: '0.65g',
      manufacturer: '제조사',
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.dark,
        home: MedicineSearchScreen(
          repository: const MockPharmacyRepository(),
          authRepository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(results: [item]),
        ),
      ),
    );
    await tester.enterText(find.byKey(const Key('medicine-name-field')), '타이레놀');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('타이레놀8시간이알서방정'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('selected-medicine-card')), findsOneWidget);
    expect(find.byKey(const Key('medicine-name-field')), findsNothing);
    expect(find.text('(아세트아미노펜)\n(0.65g/1정)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('start-inquiry-button')));
    await tester.pumpAndSettle();
    final setup = tester.widget<InquirySetupScreen>(find.byType(InquirySetupScreen));
    expect(setup.medicineItems!.single.displayName, raw);
    expect(setup.medicineItems!.single.productCode, 'LONG');
  });

  testWidgets('Typing unknown name or changing selected product never enables inquiry', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: MedicineSearchScreen(
          repository: const MockPharmacyRepository(),
          authRepository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
        ),
      ),
    );
    final field = find.byKey(const Key('medicine-name-field'));
    await tester.enterText(field, '타이레눌');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('start-inquiry-button'))).onPressed,
      isNull,
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.byType(InquirySetupScreen), findsNothing);
    expect(find.textContaining('제품명을 다시 확인'), findsOneWidget);
  });

  Future<void> openSearch(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: MedicineSearchScreen(
          repository: const MockPharmacyRepository(),
          authRepository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(
            results: [
              MedicineCatalogItem(
                productCode: 'TEST-G',
                displayName: '게보린정',
                category: 'non_prescription',
                mappingConfidence: 'unverified',
                dataSource: 'test',
                dataSourceVersion: 'test',
                syncedAt: DateTime(2026),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('clear input resets results and keeps the keyboard focus', (tester) async {
    await openSearch(tester);
    final field = find.byKey(const Key('medicine-name-field'));
    await tester.enterText(field, '게보린');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('medicine-catalog-TEST-G')), findsOneWidget);
    await tester.tap(find.byTooltip('약품명 지우기'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    expect(find.byKey(const Key('medicine-catalog-TEST-G')), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('start-inquiry-button'))).onPressed,
      isNull,
    );
  });

  testWidgets('returning from selected medicine restores the query and input focus', (
    tester,
  ) async {
    await openSearch(tester);
    final field = find.byKey(const Key('medicine-name-field'));
    await tester.enterText(field, '게보린');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('medicine-catalog-TEST-G')));
    await tester.pumpAndSettle();
    final edit = find.byKey(const Key('edit-selected-medicine-button'));
    await tester.ensureVisible(edit);
    await tester.pumpAndSettle();
    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, '게보린');
    expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
  });

  testWidgets('touching outside the field dismisses the keyboard without clearing medicine', (
    tester,
  ) async {
    await openSearch(tester);
    await tester.enterText(find.byKey(const Key('medicine-name-field')), '게보린');
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
    await tester.tapAt(const Offset(780, 450));
    await tester.pump();
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isFalse);
    expect(find.text('게보린'), findsOneWidget);
  });

  testWidgets('inquiry action stays hidden until keyboard closes after selecting a result', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await openSearch(tester);
    final button = find.byKey(const Key('start-inquiry-button'));
    expect(button, findsNothing);
    await tester.enterText(find.byKey(const Key('medicine-name-field')), '게보린');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(button, findsNothing);
    await tester.scrollUntilVisible(
      find.text('게보린정'),
      100,
      scrollable: find
          .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
          .first,
    );
    await tester.tap(find.text('게보린정'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('selected-medicine-card')), findsOneWidget);
    expect(button, findsNothing);
    tester.view.viewInsets = const FakeViewPadding();
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    expect(tester.getBottomRight(button).dy, greaterThan(844 - 100));
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(InquirySetupScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dismissing and reopening keyboard preserves query and disabled action state', (
    tester,
  ) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(tester.view.resetViewInsets);
    await openSearch(tester);
    final field = find.byKey(const Key('medicine-name-field'));
    final button = find.byKey(const Key('start-inquiry-button'));
    await tester.enterText(field, '게보린');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(button, findsNothing);

    tester.widget<EditableText>(find.byType(EditableText)).focusNode.unfocus();
    tester.view.viewInsets = const FakeViewPadding();
    await tester.pumpAndSettle();
    expect(find.text('게보린'), findsOneWidget);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.tap(field);
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    expect(button, findsNothing);
    expect(find.text('게보린'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Editing a selected catalog item invalidates its identity', (tester) async {
    await openSearch(tester);
    await tester.enterText(find.byKey(const Key('medicine-name-field')), '게보린');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('medicine-catalog-TEST-G')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('start-inquiry-button'))).onPressed,
      isNotNull,
    );
    await tester.tap(find.byKey(const Key('edit-selected-medicine-button')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('medicine-name-field')), '게보린없는약');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('start-inquiry-button'))).onPressed,
      isNull,
    );
  });

  testWidgets(
    'medicine search screen handles a long medicine name at 320px width and 2x text scale',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: YakriTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: MedicineSearchScreen(
              repository: const MockPharmacyRepository(),
              authRepository: FakeAuthRepository(),
              agreementRepository: FakeAgreementRepository(),
              medicineCatalogRepository: FakeMedicineCatalogRepository(
                results: [
                  MedicineCatalogItem(
                    productCode: 'TEST-G',
                    displayName: '게보린정',
                    category: 'non_prescription',
                    mappingConfidence: 'unverified',
                    dataSource: 'test',
                    dataSourceVersion: 'test',
                    syncedAt: DateTime(2026),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byKey(const Key('medicine-name-field')),
        80,
        scrollable: scrollable,
      );
      await tester.enterText(
        find.byKey(const Key('medicine-name-field')),
        '아주아주아주아주아주아주아주아주긴약품이름테스트정500밀리그램캡슐',
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.byKey(const Key('start-inquiry-button')),
        80,
        scrollable: scrollable,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('start-inquiry-button')), findsOneWidget);
    },
  );
}
