import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';

enum MedicineCatalogSearchStage { idle, loading, results, empty, failed }

class MedicineCatalogSearchViewModel extends ChangeNotifier {
  MedicineCatalogSearchViewModel(
    this._repository, {
    this.debounceDuration = const Duration(milliseconds: 300),
  });

  final MedicineCatalogRepository _repository;
  final Duration debounceDuration;
  Timer? _debounce;
  int _requestSequence = 0;

  MedicineCatalogSearchStage stage = MedicineCatalogSearchStage.idle;
  List<MedicineCatalogItem> results = const [];
  String? message;

  void queryChanged(String query) {
    _debounce?.cancel();
    final normalizedQuery = query.trim();
    if (normalizedQuery.length < 2) {
      _requestSequence += 1;
      stage = MedicineCatalogSearchStage.idle;
      results = const [];
      message = null;
      notifyListeners();
      return;
    }

    final requestId = ++_requestSequence;
    stage = MedicineCatalogSearchStage.loading;
    results = const [];
    message = null;
    notifyListeners();
    _debounce = Timer(
      debounceDuration,
      () => _search(normalizedQuery, requestId),
    );
  }

  Future<void> retry(String query) async {
    _debounce?.cancel();
    final normalizedQuery = query.trim();
    if (normalizedQuery.length < 2) return;
    final requestId = ++_requestSequence;
    stage = MedicineCatalogSearchStage.loading;
    message = null;
    notifyListeners();
    await _search(normalizedQuery, requestId);
  }

  Future<void> _search(String query, int requestId) async {
    try {
      final received = await _repository.search(query);
      if (requestId != _requestSequence) return;
      results = received;
      stage = received.isEmpty
          ? MedicineCatalogSearchStage.empty
          : MedicineCatalogSearchStage.results;
    } on MedicineCatalogRepositoryException catch (error) {
      if (requestId != _requestSequence) return;
      results = const [];
      message = error.message;
      stage = MedicineCatalogSearchStage.failed;
    } catch (_) {
      if (requestId != _requestSequence) return;
      results = const [];
      message = '약품 기준정보를 불러오지 못했어요. 연결을 확인한 뒤 기준정보를 다시 검색해 주세요.';
      stage = MedicineCatalogSearchStage.failed;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _requestSequence += 1;
    super.dispose();
  }
}
