import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/repositories/admin_review_repository.dart';
import 'package:yakri_patient/domain/models/admin_review.dart';

class AdminReviewViewModel extends ChangeNotifier {
  AdminReviewViewModel(this.repository);
  final AdminReviewRepository repository;
  List<AdminApplication> rows = [];
  bool loading = true, denied = false, _disposed = false;
  String? error;
  int _generation = 0;
  Future<void> load() async {
    final generation = ++_generation;
    loading = true;
    rows = [];
    error = null;
    denied = false;
    notifyListeners();
    try {
      if (!await repository.allowed()) {
        throw const AdminReviewException('관리자 권한을 다시 확인해 주세요.', accessDenied: true);
      }
      final result = await repository.applications();
      if (_disposed || generation != _generation) return;
      rows = result;
    } on AdminReviewException catch (e) {
      if (_disposed || generation != _generation) return;
      denied = e.accessDenied;
      error = e.message;
    } catch (_) {
      if (_disposed || generation != _generation) return;
      error = '신청 목록을 불러오지 못했어요.';
    }
    if (_disposed || generation != _generation) return;
    loading = false;
    notifyListeners();
  }

  void hide() {
    _generation++;
    rows = [];
    loading = true;
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
