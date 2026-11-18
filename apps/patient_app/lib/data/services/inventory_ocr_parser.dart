import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:yakri_patient/domain/models/inventory_ocr_draft.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';

/// Only clearly separated stock rows become suggestions. No product-code repair,
/// quantity arithmetic or pack-to-unit conversion is performed.
List<InventoryOcrDraftRow> parseInventoryOcrLines(Iterable<String> lines) {
  final rows = <InventoryOcrDraftRow>[];
  final pattern = RegExp(
    r'^([0-9]{6,13}|(?=[A-Za-z0-9_-]*[0-9])[A-Za-z][A-Za-z0-9_-]{2,})\s+(.{2,150}?)\s+([0-9]+)\s+(정|캡슐|병|개|상자|포|튜브|앰플|정제|tab(?:let)?s?|caps?(?:ules?)?|bottles?|boxes?|units?)$',
    caseSensitive: false,
  );
  final sensitive = RegExp(
    r'환자|주민|성명|전화|주소|patient|address|phone|signature|@',
    caseSensitive: false,
  );
  for (final raw in lines.take(2000)) {
    if (sensitive.hasMatch(raw)) continue;
    final line = raw.replaceAll(RegExp(r'[|\t]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    final match = pattern.firstMatch(line);
    if (match == null) continue;
    rows.add(
      InventoryOcrDraftRow(
        code: match[1]!,
        name: match[2]!,
        quantity: match[3]!,
        unit: match[4]!,
      ),
    );
    if (rows.length == 500) break;
  }
  return rows;
}

/// Produces only the canonical five fields after explicit pharmacist review.
List<int> inventoryOcrDraftCsv(List<InventoryOcrDraftRow> rows, String asOf) {
  if (rows.isEmpty || rows.length > 500) throw const InventoryException('확인할 재고는1~500품목이어야 해요.');
  final timestamp = asOf.trim();
  if (!RegExp(r'(?:Z|[+-]\d{2}:\d{2})$').hasMatch(timestamp) ||
      DateTime.tryParse(timestamp) == null) {
    throw const InventoryException('인쇄물의 재고 기준시각을 시간대와 함께 입력해 주세요. 예: 2026-11-17T09:00:00+09:00');
  }
  for (final row in rows) {
    if (row.code.trim().isEmpty ||
        row.name.trim().isEmpty ||
        row.unit.trim().isEmpty ||
        !RegExp(r'^\d+$').hasMatch(row.quantity.trim())) {
      throw const InventoryException('모든 품목의 코드·제품명·0 이상 정수 수량·단위를 확인해 주세요.');
    }
  }
  return utf8.encode(
    const ListToCsvConverter().convert([
      inventoryCsvHeader.split(','),
      for (final row in rows)
        [row.code.trim(), row.name.trim(), row.quantity.trim(), row.unit.trim(), timestamp],
    ]),
  );
}
