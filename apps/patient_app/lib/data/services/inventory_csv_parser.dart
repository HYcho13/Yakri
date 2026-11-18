import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';

/// Only stock fields pass this boundary; source files are never uploaded.
List<Map<String, String>> parseInventoryCsv(List<int> bytes) {
  if (bytes.length > 1024 * 1024) throw const InventoryException('CSV는1MB 이하로 선택해 주세요.');
  String text;
  try {
    text = utf8
        .decode(bytes)
        .replaceFirst('\ufeff', '')
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');
  } catch (_) {
    throw const InventoryException('UTF-8 CSV 파일로 저장해 주세요.');
  }
  final List<List<dynamic>> table;
  try {
    table = const CsvToListConverter(
      shouldParseNumbers: false,
      eol: '\n',
      allowInvalid: false,
    ).convert(text);
  } catch (_) {
    throw const InventoryException('CSV 따옴표와 구분자를 확인해 주세요.');
  }
  if (table.length < 2) throw const InventoryException('헤더와 재고 데이터가 필요해요.');
  const aliases = {
    '약품코드': 'product_code',
    '약품명': 'display_name',
    '재고수량': 'quantity',
    '단위': 'unit',
    '재고기준시각': 'as_of',
    'product_code': 'product_code',
    'display_name': 'display_name',
    'quantity': 'quantity',
    'unit': 'unit',
    'as_of': 'as_of',
  };
  final headers = table.first.map((v) => aliases[v.toString().trim()]).toList();
  if (headers.length != 5 || headers.contains(null) || headers.toSet().length != 5) {
    throw const InventoryException('양식의5개 열만 사용해 주세요: 약품코드·약품명·재고수량·단위·재고기준시각. 개인정보 열은 제외해 주세요.');
  }
  final result = <Map<String, String>>[];
  for (var n = 1; n < table.length; n++) {
    final row = table[n];
    if (row.every((v) => v.toString().trim().isEmpty)) continue;
    if (row.length != headers.length) throw InventoryException('${n + 1}행의 열 개수가 맞지 않아요.');
    result.add({for (var j = 0; j < headers.length; j++) headers[j]!: row[j].toString().trim()});
    if (result.length > 500) throw const InventoryException('한 번에500품목까지 가져올 수 있어요.');
  }
  if (result.isEmpty) throw const InventoryException('반영할 재고 행이 없어요.');
  return result;
}
