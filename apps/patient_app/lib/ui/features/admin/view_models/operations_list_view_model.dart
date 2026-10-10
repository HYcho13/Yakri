import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/repositories/operations_repository.dart';
import 'package:yakri_patient/domain/models/admin_operations.dart';

class OperationsListViewModel extends ChangeNotifier {
  OperationsListViewModel(this.repository, {this.kind, this.customer = false});
  final OperationsRepository repository;
  final AdminModule? kind;
  final bool customer;
  List<OperationItem> rows = [];
  bool loading = true;
  String? error;
  int _generation = 0;
  bool _disposed = false;
  Future<void> load({String search = ''}) async {
    final gen = ++_generation;
    loading = true;
    error = null;
    rows = [];
    notifyListeners();
    try {
      final result = customer
          ? await repository.ownSupport()
          : await repository.list(kind!, search: search);
      if (_disposed || gen != _generation) return;
      rows = result;
    } on OperationsException catch (e) {
      if (_disposed || gen != _generation) return;
      error = e.message;
    } catch (_) {
      if (_disposed || gen != _generation) return;
      error = '목록을 불러오지 못했어요.';
    }
    if (_disposed || gen != _generation) return;
    loading = false;
    notifyListeners();
  }

  void hide() {
    _generation++;
    rows = [];
    loading = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
