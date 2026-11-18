import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/services/inventory_csv_parser.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';

void main() {
  test('public sample conversion files are accepted without losing codes or units', () {
    final files = Directory('../../data/samples/generated/database_sample_v2_20261117')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.demo.csv'))
        .toList();
    expect(files, hasLength(7));
    final rows = files.expand((f) => parseInventoryCsv(f.readAsBytesSync())).toList();
    expect(rows, hasLength(9));
    expect(
      rows.every((r) => r['product_code']!.startsWith('qa-sample-v2-') && r['unit'] == '개'),
      isTrue,
    );
    expect(rows.fold<int>(0, (sum, row) => sum + int.parse(row['quantity']!)), 1516);
  });
  const header = '약품코드,약품명,재고수량,단위,재고기준시각';
  test('BOM, CRLF, quoted names and leading zero codes survive', () {
    final rows = parseInventoryCsv(
      utf8.encode('\ufeff$header\r\n00123,"제품, 이름",0,정,2026-11-17T09:00:00+09:00\r\n'),
    );
    expect(rows.single['product_code'], '00123');
    expect(rows.single['display_name'], '제품, 이름');
    expect(rows.single['quantity'], '0');
  });
  test('privacy columns, duplicate headers and malformed widths rejected', () {
    for (final csv in [
      '$header,환자명\n1,제품,1,정,시각,홍길동',
      'product_code,product_code,quantity,unit,as_of\n1,2,1,정,시각',
      '$header\n1,제품,1,정',
      '$header\n1,"닫히지 않은 이름,1,정,시각',
    ]) {
      expect(() => parseInventoryCsv(utf8.encode(csv)), throwsA(isA<InventoryException>()));
    }
  });
  test('invalid UTF8, empty files and over 500 rows rejected', () {
    expect(() => parseInventoryCsv([0xff]), throwsA(isA<InventoryException>()));
    expect(() => parseInventoryCsv(utf8.encode(header)), throwsA(isA<InventoryException>()));
    expect(
      () =>
          parseInventoryCsv(utf8.encode('$header\n${List.filled(501, '1,제품,1,정,시각').join('\n')}')),
      throwsA(isA<InventoryException>()),
    );
  });
}
