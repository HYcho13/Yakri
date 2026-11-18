import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:yakri_patient/data/repositories/inventory_ocr_repository.dart';
import 'package:yakri_patient/data/services/prescription_text_recognizer.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';

class Picker extends ImagePicker {
  Picker(this.path);
  final String? path;
  ImageSource? selected;
  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    selected = source;
    return path == null ? null : XFile(path!);
  }
}

class Recognizer extends PrescriptionTextRecognizer {
  Recognizer({this.fail = false});
  final bool fail;
  String? seenPath;
  @override
  Future<List<String>> recognizeInventoryLines(String imagePath) async {
    seenPath = imagePath;
    expect(await File(imagePath).exists(), true);
    if (fail) throw PlatformException(code: 'recognition_failed');
    return ['000123456 시험약500mg 12 정'];
  }
}

void main() {
  test('selection cancellation performs no recognition', () async {
    final recognizer = Recognizer();
    expect(
      await DeviceInventoryOcrRepository(picker: Picker(null), recognizer: recognizer).recognize(),
      null,
    );
    expect(recognizer.seenPath, null);
  });
  for (final fail in [false, true]) {
    test(
      'owned OCR copy is removed after ${fail ? 'failure' : 'success'} without deleting source',
      () async {
        final directory = await Directory.systemTemp.createTemp('stock_source_test_');
        addTearDown(() => directory.delete(recursive: true));
        final source = await File('${directory.path}/source.png').writeAsBytes([1, 2, 3]);
        final recognizer = Recognizer(fail: fail), picker = Picker(source.path);
        final repository = DeviceInventoryOcrRepository(picker: picker, recognizer: recognizer);
        if (fail) {
          await expectLater(repository.recognize(), throwsA(isA<InventoryException>()));
        } else {
          final rows = await repository.recognize();
          expect(rows?.rows.single.quantity, '12');
          expect(rows?.previewBytes, [1, 2, 3]);
        }
        expect(picker.selected, ImageSource.gallery);
        expect(recognizer.seenPath, isNot(source.path));
        expect(await File(recognizer.seenPath!).exists(), false);
        expect(await source.exists(), true);
      },
    );
  }
  test('camera cache capture is deleted along with the owned OCR copy', () async {
    final directory = await Directory.systemTemp.createTemp('stock_camera_test_');
    addTearDown(() => directory.delete(recursive: true));
    final capture = await File('${directory.path}/capture.jpg').writeAsBytes([1, 2, 3]);
    final recognizer = Recognizer(), picker = Picker(capture.path);
    await DeviceInventoryOcrRepository(
      picker: picker,
      recognizer: recognizer,
    ).recognize(camera: true);
    expect(picker.selected, ImageSource.camera);
    expect(await capture.exists(), false);
    expect(await File(recognizer.seenPath!).exists(), false);
  });
}
