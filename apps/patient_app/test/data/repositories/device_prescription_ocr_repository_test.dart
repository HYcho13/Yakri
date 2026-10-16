import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:yakri_patient/data/repositories/device_prescription_ocr_repository.dart';
import 'package:yakri_patient/data/repositories/prescription_ocr_repository.dart';
import 'package:yakri_patient/data/services/prescription_text_recognizer.dart';

void main() {
  test('successful OCR deletes the capture and returns only filtered candidates', () async {
    final directory = await Directory.systemTemp.createTemp('yakri-ocr-test-');
    addTearDown(() => directory.delete(recursive: true));
    final image = File('${directory.path}/capture.jpg')..writeAsBytesSync([1]);
    final repository = DevicePrescriptionOcrRepository(
      picker: _Picker(XFile(image.path)),
      recognizer: _Recognizer(),
    );

    final result = await repository.captureAndRecognize();

    expect(result!.medicineNames, ['타이레놀정 500mg']);
    expect(result.obscuredPreviewPng, isNull);
    expect(await image.exists(), isFalse);
  });

  test('medicine-bag capture uses bag labels and removes the original image', () async {
    final directory = await Directory.systemTemp.createTemp('yakri-bag-ocr-test-');
    addTearDown(() => directory.delete(recursive: true));
    final image = File('${directory.path}/bag.jpg')..writeAsBytesSync([1]);
    final repository = DevicePrescriptionOcrRepository(
      picker: _Picker(XFile(image.path)),
      recognizer: _Recognizer(
        lines: [
          '환자명 홍길동',
          '약품명: 타이레놀정 500mg 1회 1정',
          '복용법 1일 3회',
        ],
      ),
    );

    final result = await repository.captureAndRecognize(source: MedicineScanSource.medicineBag);

    expect(result!.medicineNames, ['타이레놀정 500mg']);
    expect(result.redactedLineCount, 1);
    expect(await image.exists(), isFalse);
  });

  test('failed OCR still deletes the private capture', () async {
    final directory = await Directory.systemTemp.createTemp('yakri-ocr-test-');
    addTearDown(() => directory.delete(recursive: true));
    final image = File('${directory.path}/capture.jpg')..writeAsBytesSync([1]);
    final repository = DevicePrescriptionOcrRepository(
      picker: _Picker(XFile(image.path)),
      recognizer: _Recognizer(fail: true),
    );

    await expectLater(repository.captureAndRecognize(), throwsA(isA<PrescriptionOcrException>()));
    expect(await image.exists(), isFalse);
  });

  test('valid capture returns only the tiny obscured preview and deletes the original', () async {
    final directory = await Directory.systemTemp.createTemp('yakri-ocr-preview-');
    addTearDown(() => directory.delete(recursive: true));
    final image = File('${directory.path}/capture.png')
      ..writeAsBytesSync(File('assets/images/app_icon_light.png').readAsBytesSync());
    final repository = DevicePrescriptionOcrRepository(
      picker: _Picker(XFile(image.path)),
      recognizer: _Recognizer(),
    );

    final result = await repository.captureAndRecognize();

    expect(result!.obscuredPreviewPng, isNotNull);
    expect(await image.exists(), isFalse);
  });

  test('camera cancellation leaves no result', () async {
    final repository = DevicePrescriptionOcrRepository(picker: _Picker(null));
    expect(await repository.captureAndRecognize(), isNull);
  });
}

class _Picker extends ImagePicker {
  _Picker(this.image);
  final XFile? image;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async => image;
}

class _Recognizer extends PrescriptionTextRecognizer {
  _Recognizer({this.fail = false, this.lines});
  final bool fail;
  final List<String>? lines;

  @override
  Future<List<String>> recognizeLines(String imagePath) async {
    if (fail) throw PlatformException(code: 'recognition_failed');
    return lines ?? ['환자명 홍길동', '타이레놀정 500mg'];
  }
}
