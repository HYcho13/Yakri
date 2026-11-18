import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/repositories/inventory_ocr_repository.dart';
import 'package:yakri_patient/data/services/inventory_ocr_parser.dart';
import 'package:yakri_patient/domain/models/inventory_ocr_draft.dart';
import 'package:yakri_patient/data/repositories/pharmacy_inventory_repository.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';

class PharmacyInventoryViewModel extends ChangeNotifier {
  PharmacyInventoryViewModel(this.repository, {InventoryOcrRepository? ocr})
    : ocr = ocr ?? DeviceInventoryOcrRepository();
  final InventoryOcrRepository ocr;
  final PharmacyInventoryRepository repository;
  List<InventoryPharmacy> pharmacies = [];
  List<InventoryItem> rows = [];
  String? selected, error, notice;
  String search = '';
  int offset = 0, total = 0, _generation = 0;
  bool loading = false, busy = false, _disposed = false, _visible = true;
  InventoryPreview? preview;

  Future<void> loadPharmacies() async {
    if (busy || _disposed) return;
    final gen = ++_generation;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final list = await repository.pharmacies();
      if (_disposed || gen != _generation) return;
      pharmacies = list;
      if (!list.any((p) => p.id == selected)) selected = list.firstOrNull?.id;
      preview = null;
      rows = [];
      offset = 0;
      if (selected != null) await load();
    } catch (e) {
      if (!_disposed && gen == _generation) {
        pharmacies = [];
        rows = [];
        selected = null;
        error = _message(e);
      }
    } finally {
      if (!_disposed && gen == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> choose(String id) async {
    if (busy || !pharmacies.any((p) => p.id == id)) return;
    selected = id;
    preview = null;
    rows = [];
    offset = 0;
    notice = null;
    await load();
  }

  Future<void> load() async {
    final id = selected;
    if (id == null || _disposed) return;
    final gen = ++_generation;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final page = await repository.list(id, search: search, offset: offset);
      if (_disposed || gen != _generation) return;
      rows = page.rows;
      total = page.total;
    } catch (e) {
      if (!_disposed && gen == _generation) {
        rows = [];
        total = 0;
        error = _message(e);
      }
    } finally {
      if (!_disposed && gen == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> prepare({bool mysql = false}) async {
    if (busy || selected == null) return;
    final id = selected!;
    final gen = ++_generation;
    busy = true;
    loading = false;
    error = null;
    notice = null;
    preview = null;
    notifyListeners();
    try {
      final next = mysql ? await repository.fetchMysqlDemo(id) : await repository.pickCsv(id);
      if (!_disposed && _visible && gen == _generation) preview = next;
    } catch (e) {
      if (!_disposed && gen == _generation) error = _message(e);
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<InventoryOcrDraft?> recognizeStock({bool camera = false}) async {
    if (busy || selected == null || _disposed) return null;
    final gen = ++_generation;
    busy = true;
    loading = false;
    error = null;
    notice = null;
    preview = null;
    notifyListeners();
    try {
      final draft = await ocr.recognize(camera: camera);
      if (!_disposed && _visible && gen == _generation) return draft;
    } catch (e) {
      if (!_disposed && gen == _generation) error = _message(e);
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
    return null;
  }

  Future<bool> prepareOcrDraft(
    List<InventoryOcrDraftRow> draft,
    String asOf, {
    required String expectedPharmacyId,
  }) async {
    if (_disposed || busy) return false;
    if (selected == null || selected != expectedPharmacyId) {
      preview = null;
      error = '선택한 약국이 바뀌었어요. 원래 약국을 다시 선택한 뒤 재고표를 새로 인식해 주세요.';
      notifyListeners();
      return false;
    }
    final gen = ++_generation, id = selected!;
    busy = true;
    loading = false;
    error = null;
    notice = null;
    preview = null;
    notifyListeners();
    try {
      final csv = inventoryOcrDraftCsv(draft, asOf);
      final next = await repository.prepareCsv(id, csv);
      if (_disposed || !_visible || gen != _generation) return false;
      preview = next;
      return true;
    } catch (e) {
      if (!_disposed && gen == _generation) error = _message(e);
      return false;
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<void> commit() async {
    if (busy || preview?.canCommit != true) return;
    final gen = ++_generation;
    final batch = preview!.batchId!;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final result = await repository.commit(batch);
      if (_disposed || !_visible || gen != _generation) return;
      preview = null;
      notice = result.message;
      await load();
    } catch (e) {
      if (!_disposed && gen == _generation) {
        preview = null;
        error = _message(e);
      }
    } finally {
      if (!_disposed) {
        busy = false;
        notifyListeners();
      }
    }
  }

  void dismissPreview() {
    if (!busy) {
      preview = null;
      notifyListeners();
    }
  }

  void show() {
    _visible = true;
  }

  void hide() {
    _visible = false;
    // Android document picker may pause the app; keep its pending result valid,
    // but display it only after the app becomes visible again.
    if (!busy) _generation++;
    rows = [];
    preview = null;
    notifyListeners();
  }

  String _message(Object e) => e is InventoryException ? e.message : '재고를 확인하지 못했어요. 다시 시도해 주세요.';
  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
