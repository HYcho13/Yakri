import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/symptom_search_repository.dart';
import 'package:yakri_patient/domain/models/symptom_medicine.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/search/views/symptom_search_screen.dart';

class _Repository implements SymptomSearchRepository {
  final requests = <SymptomKeyword>[];
  final operations = <Completer<SymptomSearchResult>>[];
  @override
  Future<SymptomSearchResult> search(SymptomKeyword symptom) {
    requests.add(symptom);
    final operation = Completer<SymptomSearchResult>();
    operations.add(operation);
    return operation.future;
  }
}

SymptomSearchResult _result(String name, {bool empty = false, int count = 1}) =>
    SymptomSearchResult.fromMap({
      'fetchedAt': '2026-09-26T00:00:00Z',
      'items': empty
          ? <Map<String, dynamic>>[]
          : [
              for (var i = 0; i < count; i++)
                {
                  'itemSeq': '123',
                  'itemName': count == 1 ? name : '$name $i',
                  'manufacturer': '테스트 업체',
                  'efficacy': '두통, 치통 완화',
                  'warning': '경고 확인',
                  'precautions': '주의사항 확인',
                  'interactions': '상호작용 확인',
                  'sideEffects': '부작용 확인',
                  'updatedAt': '2026-09-26',
                },
            ],
    });

void main() {
  testWidgets('source sheet shows full attribution and results contain no image widgets', (
    tester,
  ) async {
    final repository = _Repository();
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: SymptomSearchScreen(repository: repository, initialSymptom: SymptomKeyword.headache),
      ),
    );
    repository.operations.single.complete(_result('검증 제품'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    await tester.ensureVisible(find.text('출처 보기'));
    await tester.tap(find.text('출처 보기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('식품의약품안전처_의약품개요정보(e약은요)'), findsOneWidget);
    expect(find.textContaining('운영하거나 특정 약품을 추천'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('large results paginate and category change resets the page', (tester) async {
    final repository = _Repository();
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: SymptomSearchScreen(repository: repository, initialSymptom: SymptomKeyword.headache),
      ),
    );
    repository.operations.single.complete(_result('제품', count: 21));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2 페이지'), findsOneWidget);
    expect(find.text('제품 20'), findsNothing);
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2 페이지'), findsOneWidget);
    expect(find.text('제품 20'), findsOneWidget);
    expect(find.text('제품 0'), findsNothing);
    await tester.tap(find.text('치통'));
    await tester.pump();
    repository.operations.last.complete(_result('새 제품'));
    await tester.pumpAndSettle();
    expect(find.text('새 제품'), findsOneWidget);
  });

  testWidgets('category change discards stale result; detail confirms medicine selection', (
    tester,
  ) async {
    final repository = _Repository();
    SymptomMedicine? chosen;
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                chosen = await Navigator.of(context).push<SymptomMedicine>(
                  MaterialPageRoute(builder: (_) => SymptomSearchScreen(repository: repository)),
                );
              },
              child: const Text('열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('통증·해열'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('두통'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('치통'));
    await tester.pump();
    repository.operations[0].complete(_result('오래된 결과'));
    await tester.pump();
    expect(find.text('오래된 결과'), findsNothing);
    repository.operations[1].complete(_result('선택할 제품'));
    await tester.pumpAndSettle();
    expect(repository.requests, [SymptomKeyword.headache, SymptomKeyword.toothache]);
    await tester.ensureVisible(find.text('선택할 제품'));
    await tester.tap(find.text('선택할 제품'));
    await tester.pumpAndSettle();
    expect(find.text('효능'), findsOneWidget);
    expect(find.text('식약처에서 의약품 정보 확인'), findsOneWidget);
    expect(chosen, isNull);
    await tester.scrollUntilVisible(
      find.text('이 약품명으로 검색하기'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('이 약품명으로 검색하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이 약품명으로 검색하기'));
    await tester.pumpAndSettle();
    expect(chosen?.name, '선택할 제품');
  });

  testWidgets('source error offers retry and empty success has a separate message', (tester) async {
    final repository = _Repository();
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: SymptomSearchScreen(repository: repository, initialSymptom: SymptomKeyword.headache),
      ),
    );
    repository.operations.single.completeError(const SymptomSearchException('연결을 준비 중이에요'));
    await tester.pumpAndSettle();
    expect(find.text('연결을 준비 중이에요'), findsOneWidget);
    await tester.tap(find.text('다시 시도'));
    await tester.pump();
    repository.operations.last.complete(_result('', empty: true));
    await tester.pumpAndSettle();
    expect(find.textContaining('해당 단어를 찾지 못했어요'), findsOneWidget);
  });

  testWidgets('small screen with large text keeps categories accessible', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.dark,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: SymptomSearchScreen(repository: _Repository()),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('소화·장'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('소화·장'));
    await tester.pumpAndSettle();
    expect(find.text('변비'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
