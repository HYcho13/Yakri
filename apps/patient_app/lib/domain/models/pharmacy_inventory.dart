const inventoryCsvHeader = '약품코드,약품명,재고수량,단위,재고기준시각';

class InventoryCommitResult {
  const InventoryCommitResult(this.appliedCount, {this.alreadyApplied = false});
  final int appliedCount;
  final bool alreadyApplied;
  String get message => alreadyApplied
      ? '이미 반영된 자료예요. 재고를 중복으로 변경하지 않았어요.'
      : '$appliedCount품목을 반영했어요. 최신 목록과 기준시각을 확인해 주세요.';
  factory InventoryCommitResult.fromMap(Map<String, dynamic> value) {
    final count = value['applied_count'];
    if (count is! int || count < 0 || value['already_applied'] is! bool) {
      throw const InventoryException('반영 결과를 확인하지 못했어요. 최신 재고를 다시 조회해 주세요.');
    }
    return InventoryCommitResult(count, alreadyApplied: value['already_applied'] as bool);
  }
}

class InventoryPharmacy {
  const InventoryPharmacy(this.id, this.name);
  final String id, name;
  factory InventoryPharmacy.fromMap(Map<String, dynamic> v) =>
      InventoryPharmacy(v['pharmacy_id'] as String, v['display_name'] as String);
}

class InventoryItem {
  const InventoryItem({
    required this.code,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.asOf,
    required this.source,
    this.stale = false,
  });
  final String code, name, unit, source;
  final int quantity;
  final DateTime asOf;
  final bool stale;
  factory InventoryItem.fromMap(Map<String, dynamic> v) => InventoryItem(
    code: v['product_code'] as String,
    name: v['display_name'] as String,
    quantity: (v['quantity'] as num).toInt(),
    unit: v['unit'] as String,
    asOf: DateTime.parse(v['as_of'] as String),
    source: v['source_type'] as String? ?? 'csv',
    stale: v['is_stale'] == true,
  );
}

class InventoryPreview {
  const InventoryPreview({
    required this.batchId,
    required this.rows,
    required this.errors,
    required this.source,
  });
  final String? batchId;
  final List<InventoryItem> rows;
  final List<String> errors;
  final String source;
  bool get canCommit => batchId != null && errors.isEmpty && rows.isNotEmpty;
  factory InventoryPreview.fromMap(Map<String, dynamic> v) => InventoryPreview(
    batchId: v['batch_id'] as String?,
    source: v['source_type'] as String? ?? 'csv',
    rows: [
      for (final row in v['rows'] as List? ?? [])
        InventoryItem.fromMap(Map<String, dynamic>.from(row as Map)),
    ],
    errors: [
      for (final error in v['errors'] as List? ?? []) '데이터 ${error['row']}행: ${error['message']}',
    ],
  );
}

class InventoryPage {
  const InventoryPage(this.rows, this.total);
  final List<InventoryItem> rows;
  final int total;
}

class InventoryException implements Exception {
  const InventoryException(this.message);
  final String message;
}
