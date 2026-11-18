import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/services/inventory_ocr_geometry.dart';
import 'package:yakri_patient/data/services/inventory_ocr_parser.dart';
import 'package:yakri_patient/data/services/prescription_text_recognizer.dart';

Map<String, dynamic> box(
  String text,
  double left,
  double top, {
  double width = .15,
  double height = .025,
}) => {'text': text, 'left': left, 'top': top, 'width': width, 'height': height};
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'columnwise blocks group on same baseline then sort left to right without merging nearby rows',
    () {
      final blocks = [
        box('QA-PRINT-001', .02, .2),
        box('QA-PRINT-002', .02, .24),
        box('Synthetic item A', .25, .201, width: .3),
        box('Synthetic item B', .25, .241, width: .3),
        box('12', .65, .199),
        box('0', .65, .239),
        box('tablets', .82, .2),
        box('capsules', .82, .24),
      ];
      final lines = groupInventoryOcrBlocks(blocks);
      expect(lines, [
        'QA-PRINT-001  Synthetic item A  12  tablets',
        'QA-PRINT-002  Synthetic item B  0  capsules',
      ]);
      expect(parseInventoryOcrLines(lines).map((x) => x.quantity), ['12', '0']);
    },
  );
  test('overlapping cells and misaligned quantity cannot silently become stock rows', () {
    expect(
      groupInventoryOcrBlocks([
        box('QA-PRINT-001', .02, .2, width: .5),
        box('Drug item', .25, .2, width: .3),
        box('12', .65, .2),
        box('tablets', .82, .2),
      ]),
      isEmpty,
    );
    final lines = groupInventoryOcrBlocks([
      box('QA-PRINT-001', .02, .2),
      box('Drug item', .25, .2, width: .3),
      box('12', .65, .24),
      box('tablets', .82, .2),
    ]);
    expect(parseInventoryOcrLines(lines), isEmpty);
  });
  test('rejects invalid geometry and bounded payload violations', () {
    for (final value in [
      box('x', -.1, .1),
      box('x', .9, .1),
      box('x', .1, double.nan),
      box('x', .1, .1, height: 0),
      {'text': 'x'},
    ]) {
      expect(() => groupInventoryOcrBlocks([value]), throwsFormatException);
    }
    expect(
      () => groupInventoryOcrBlocks(List.filled(2001, box('x', .1, .1))),
      throwsFormatException,
    );
    expect(() => groupInventoryOcrBlocks([box('x' * 100001, .1, .1)]), throwsFormatException);
  });
  const channel = MethodChannel('stock_ocr_contract_test');
  const recognizer = PrescriptionTextRecognizer(channel: channel);
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );
  test('inventory geometry method is separate from the original prescription method', () async {
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        calls.add(call.method);
        expect(call.arguments, {'path': '/local/stock.png'});
        if (call.method == 'recognizeInventoryBlocks') {
          return [box('QA-1', .1, .1), box('Stock item 12 tablets', .3, .1, width: .6)];
        }
        return ['original prescription line'];
      },
    );
    expect(await recognizer.recognizeInventoryLines('/local/stock.png'), [
      'QA-1  Stock item 12 tablets',
    ]);
    expect(await recognizer.recognizeLines('/local/stock.png'), ['original prescription line']);
    expect(calls, ['recognizeInventoryBlocks', 'recognizeLines']);
  });
  test('older native channel falls back to original lines without geometry guesses', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        if (call.method == 'recognizeInventoryBlocks') {
          throw MissingPluginException();
        }
        return ['QA-PRINT-001  Stock item  12  tablets'];
      },
    );
    expect(await recognizer.recognizeInventoryLines('/local/stock.png'), [
      'QA-PRINT-001  Stock item  12  tablets',
    ]);
  });
  test('actual macOS Vision canonical fixture is grouped with production logic', () {
    final file = File(
      '../../data/samples/printed_inventory_20261117/vision_synthetic_stock_geometry.json',
    );
    expect(file.existsSync(), true, reason: 'Recorded public-sample OCR evidence must be present');
    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final lines = groupInventoryOcrBlocks(data['lines'] as List);
    final rows = parseInventoryOcrLines(lines);
    expect(
      rows,
      isNotEmpty,
      reason: 'Canonical stock table cells should form at least one safe review row',
    );
    expect(rows.any((r) => r.quantity == '12' && r.unit == 'tablets'), true);
    expect(rows.map((r) => r.code), ['QA-PRINT-001', 'QA-PRINT-002']);
    expect(rows.map((r) => r.quantity), ['12', '0']);
    expect(rows.map((r) => r.unit), ['tablets', 'capsules']);
  });
}
