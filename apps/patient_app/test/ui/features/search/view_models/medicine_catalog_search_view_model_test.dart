import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/ui/features/search/view_models/medicine_catalog_search_view_model.dart';

void main() {
  group('MedicineCatalogSearchViewModel', () {
    test('does not search a query shorter than two characters', () {
      final repository = _FakeRepository();
      final viewModel = _viewModel(repository);
      addTearDown(viewModel.dispose);

      viewModel.queryChanged('약');

      expect(viewModel.stage, MedicineCatalogSearchStage.idle);
      expect(repository.queries, isEmpty);
    });

    test('publishes repository results', () async {
      final repository = _FakeRepository(results: [_medicine('A', '가나다정')]);
      final viewModel = _viewModel(repository);
      addTearDown(viewModel.dispose);

      viewModel.queryChanged('가나');
      await _flushTimers();

      expect(viewModel.stage, MedicineCatalogSearchStage.results);
      expect(viewModel.results.single.displayName, '가나다정');
    });

    test('publishes a distinct empty state', () async {
      final viewModel = _viewModel(_FakeRepository());
      addTearDown(viewModel.dispose);

      viewModel.queryChanged('없는약');
      await _flushTimers();

      expect(viewModel.stage, MedicineCatalogSearchStage.empty);
      expect(viewModel.results, isEmpty);
    });

    test('keeps manual inquiry available when catalog search fails', () async {
      final viewModel = _viewModel(
        _FakeRepository(
          error: const MedicineCatalogRepositoryException('연결 실패'),
        ),
      );
      addTearDown(viewModel.dispose);

      viewModel.queryChanged('검색약');
      await _flushTimers();

      expect(viewModel.stage, MedicineCatalogSearchStage.failed);
      expect(viewModel.message, '연결 실패');
    });

    test('ignores an older response that completes after a newer query', () async {
      final repository = _DeferredRepository();
      final viewModel = _viewModel(repository);
      addTearDown(viewModel.dispose);

      viewModel.queryChanged('첫번째');
      await _flushTimers();
      viewModel.queryChanged('두번째');
      await _flushTimers();

      repository.complete('두번째', [_medicine('B', '두번째정')]);
      await _flushTimers();
      repository.complete('첫번째', [_medicine('A', '첫번째정')]);
      await _flushTimers();

      expect(viewModel.results.single.displayName, '두번째정');
    });
  });
}

MedicineCatalogSearchViewModel _viewModel(
  MedicineCatalogRepository repository,
) {
  return MedicineCatalogSearchViewModel(
    repository,
    debounceDuration: Duration.zero,
  );
}

Future<void> _flushTimers() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

MedicineCatalogItem _medicine(String code, String name) {
  return MedicineCatalogItem(
    productCode: code,
    displayName: name,
    category: 'prescription',
    mappingConfidence: 'official',
    dataSource: 'test',
    dataSourceVersion: '2026-09',
    syncedAt: DateTime.utc(2026, 9, 18),
  );
}

class _FakeRepository implements MedicineCatalogRepository {
  _FakeRepository({this.results = const [], this.error});

  final List<MedicineCatalogItem> results;
  final MedicineCatalogRepositoryException? error;
  final List<String> queries = [];

  @override
  bool get isConfigured => true;

  @override
  Future<List<MedicineCatalogItem>> search(
    String query, {
    int limit = 20,
  }) async {
    queries.add(query);
    if (error case final repositoryError?) throw repositoryError;
    return results;
  }
}

class _DeferredRepository implements MedicineCatalogRepository {
  final Map<String, Completer<List<MedicineCatalogItem>>> _requests = {};

  @override
  bool get isConfigured => true;

  @override
  Future<List<MedicineCatalogItem>> search(
    String query, {
    int limit = 20,
  }) {
    return (_requests[query] = Completer<List<MedicineCatalogItem>>()).future;
  }

  void complete(String query, List<MedicineCatalogItem> results) {
    _requests[query]!.complete(results);
  }
}
