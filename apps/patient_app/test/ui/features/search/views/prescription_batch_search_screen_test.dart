import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/search/views/prescription_batch_search_screen.dart';

class _Catalog implements MedicineCatalogRepository {
  _Catalog(this.searchResult);

  final Future<List<MedicineCatalogItem>> Function(String query) searchResult;
  final List<String> queries = [];

  @override
  bool get isConfigured => true;

  @override
  Future<List<MedicineCatalogItem>> search(String query, {int limit = 20}) {
    queries.add(query);
    return searchResult(query);
  }
}

MedicineCatalogItem _item(String name, String code) => MedicineCatalogItem(
  productCode: code,
  displayName: name,
  category: 'prescription',
  mappingConfidence: 'verified',
  dataSource: 'test',
  dataSourceVersion: 'test',
  syncedAt: DateTime(2026),
);

void main() {
  testWidgets('세 OCR 검색어를 동시에 검색하고 모두 선택해야 다음 단계로 간다', (tester) async {
    final pending = {
      for (final name in ['첫약', '둘째약', '셋째약']) name: Completer<List<MedicineCatalogItem>>(),
    };
    final catalog = _Catalog((query) => pending[query]!.future);
    List<MedicineCatalogItem>? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selected = await Navigator.of(context).push<List<MedicineCatalogItem>>(
                  MaterialPageRoute(
                    builder: (_) => PrescriptionBatchSearchScreen(
                      medicineNames: const ['첫약', '둘째약', '셋째약'],
                      repository: catalog,
                    ),
                  ),
                );
              },
              child: const Text('시작'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('시작'));
    await tester.pump();
    expect(catalog.queries, ['첫약', '둘째약', '셋째약']);

    for (final (index, name) in ['첫약', '둘째약', '셋째약'].indexed) {
      pending[name]!.complete([_item('$name 공식제품', 'P$index')]);
    }
    await tester.pumpAndSettle();
    final scrollable = find
        .descendant(
          of: find.byKey(const Key('prescription-batch-search')),
          matching: find.byType(Scrollable),
        )
        .first;
    for (var index = 0; index < 3; index++) {
      final key = Key('prescription-batch-result-$index-P$index');
      await tester.dragUntilVisible(find.byKey(key), scrollable, const Offset(0, -250));
      await tester.tap(find.byKey(key));
      await tester.pumpAndSettle();
    }
    final button = find.byKey(const Key('prescription-batch-continue'));
    await tester.dragUntilVisible(button, scrollable, const Offset(0, -250));
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(selected?.map((item) => item.productCode).toList(), ['P0', 'P1', 'P2']);
  });

  testWidgets('빈 결과는 해당 검색어만 수정하고 다른 선택은 유지한다', (tester) async {
    final catalog = _Catalog(
      (query) async => switch (query) {
        '없는약' => const [],
        '고친약' => [_item('고친약 공식제품', 'P2')],
        _ => [_item('첫약 공식제품', 'P1')],
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: PrescriptionBatchSearchScreen(
          medicineNames: const ['첫약', '없는약'],
          repository: catalog,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final missingCandidate = find.byKey(const Key('prescription-batch-candidate-1'));
    expect(
      find.descendant(
        of: missingCandidate,
        matching: find.textContaining('검색 결과만으로 처방전 필요 여부를 판단하지 않아요.'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: missingCandidate, matching: find.textContaining('전문의약품')),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key('prescription-batch-result-0-P1')));
    await tester.pumpAndSettle();
    final continueButton = find.byKey(const Key('prescription-batch-continue'));
    final scrollable = find
        .descendant(
          of: find.byKey(const Key('prescription-batch-search')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.dragUntilVisible(continueButton, scrollable, const Offset(0, -250));
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);
    await tester.dragUntilVisible(
      find.byKey(const Key('prescription-batch-query-1')),
      scrollable,
      const Offset(0, 250),
    );
    await tester.enterText(find.byKey(const Key('prescription-batch-query-1')), '고친약');
    await tester.tap(find.byTooltip('후보 2 다시 검색'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.byKey(const Key('prescription-batch-result-1-P2')),
      scrollable,
      const Offset(0, -250),
    );
    await tester.tap(find.byKey(const Key('prescription-batch-result-1-P2')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(continueButton).onPressed, isNotNull);
    expect(catalog.queries, ['첫약', '없는약', '고친약']);
  });

  testWidgets('좁은 화면과 큰 글자에서도 빈 검색 결과와 다음 버튼을 읽을 수 있다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.dark,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: PrescriptionBatchSearchScreen(
            medicineNames: const ['첫약', '둘째약', '셋째약'],
            repository: _Catalog((_) async => const []),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final scrollable = find
        .descendant(
          of: find.byKey(const Key('prescription-batch-search')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.dragUntilVisible(
      find.byKey(const Key('prescription-batch-continue')),
      scrollable,
      const Offset(0, -250),
    );
    expect(tester.takeException(), isNull);
  });
}
