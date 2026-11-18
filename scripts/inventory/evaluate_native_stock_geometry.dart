// Run from apps/patient_app:
// dart --packages=.dart_tool/package_config.json ../../scripts/inventory/evaluate_native_stock_geometry.dart
import 'dart:convert';
import 'dart:io';

import '../../apps/patient_app/lib/data/services/inventory_ocr_geometry.dart';
import '../../apps/patient_app/lib/data/services/inventory_ocr_parser.dart';

void main() {
  final directory = Directory('../../data/samples/printed_inventory_20261117');
  final result = <String, Object?>{
    'scope': 'Actual macOS Vision blocks -> production Dart same-baseline grouping -> unverified stock row parser. Not physical iOS accuracy or model training.',
    'files': [
      for (final name in ['public_template', 'synthetic_stock'])
        evaluate(directory, name),
    ],
  };
  File('${directory.path}/native_geometry_metrics.json').writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(result)}\n',
  );
  for (final value in result['files'] as List) {
    final row = value as Map;
    stdout.writeln(
      '${row['image']}: ${row['grouped_line_count']} grouped lines, ${row['draft_count']} unverified draft rows',
    );
  }
}

Map<String, Object?> evaluate(Directory directory, String name) {
  final input = jsonDecode(
    File('${directory.path}/vision_${name}_geometry.json').readAsStringSync(),
  ) as Map;
  final lines = groupInventoryOcrBlocks(input['lines'] as List);
  final rows = parseInventoryOcrLines(lines);
  return {
    'image': input['image'],
    'grouped_line_count': lines.length,
    'grouped_lines': lines,
    'draft_count': rows.length,
    'draft_rows': [
      for (final row in rows)
        {
          'product_code': row.code,
          'display_name': row.name,
          'quantity': row.quantity,
          'unit': row.unit,
          'as_of': '',
        },
    ],
    'commit_ready_without_review': false,
    'missing_fields_not_guessed': [
      'as_of',
      if (name == 'public_template') 'unit and Korean catalog code',
    ],
  };
}
