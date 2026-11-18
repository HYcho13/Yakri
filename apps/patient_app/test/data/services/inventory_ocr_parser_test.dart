import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/services/inventory_csv_parser.dart';
import 'package:yakri_patient/data/services/inventory_ocr_parser.dart';
import 'package:yakri_patient/domain/models/inventory_ocr_draft.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';

void main() {
  test('extracts clearly separated rows preserving zeros, units and exact codes', () {
    final rows = parseInventoryOcrLines([
      '약품코드 약품명 재고수량 단위',
      '000123456 | 시험약500mg | 0 | 정',
      'QA-test-1\tTest drug 100mg\t12\ttablets',
      '8801234567890 다른시험약 8 상자',
    ]);
    expect(rows.length, 3);
    expect(rows.first.code, '000123456');
    expect(rows.first.quantity, '0');
    expect(rows[1].name, 'Test drug 100mg');
    expect(rows.last.code, '8801234567890');
    expect(rows.last.unit, '상자');
  });
  test('does not guess ambiguous, decimal, missing-unit or private rows', () {
    expect(
      parseInventoryOcrLines([
        '시험약 12 정',
        'Paracetamol 500mg 100 tablets',
        '123456 시험약 O 정',
        '123456 시험약 1.5 정',
        '123456 시험약 12',
        '123456 환자홍길동 시험약 12 정',
        '123456 약품명 8 10 2',
      ]),
      isEmpty,
    );
  });
  test('only reviewed fields serialize and remain compatible with strict CSV parser', () {
    final csv = inventoryOcrDraftCsv([
      const InventoryOcrDraftRow(code: '001234', name: '시험약, 500mg', quantity: '0', unit: '정'),
    ], '2026-11-17T09:00:00+09:00');
    final rows = parseInventoryCsv(csv);
    expect(rows.single['product_code'], '001234');
    expect(rows.single['display_name'], '시험약, 500mg');
    expect(rows.single.keys, hasLength(5));
  });
  test('missing fields and missing source timestamp block server submission', () {
    const row = InventoryOcrDraftRow(code: '123456', name: '시험약', quantity: '12', unit: '정');
    for (final timestamp in ['', '2026-11-17T09:00:00', 'invalid+09:00']) {
      expect(() => inventoryOcrDraftCsv([row], timestamp), throwsA(isA<InventoryException>()));
    }
    expect(
      () => inventoryOcrDraftCsv([const InventoryOcrDraftRow()], '2026-11-17T09:00:00+09:00'),
      throwsA(isA<InventoryException>()),
    );
    expect(
      () => inventoryOcrDraftCsv([], '2026-11-17T09:00:00+09:00'),
      throwsA(isA<InventoryException>()),
    );
  });
}
