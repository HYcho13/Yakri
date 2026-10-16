import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:yakri_patient/data/repositories/device_prescription_ocr_repository.dart';
import 'package:yakri_patient/data/repositories/prescription_ocr_repository.dart';
import 'package:yakri_patient/data/services/prescription_text_recognizer.dart';

void main() {
  for (final entry in <(String, Object, PrescriptionOcrFailure)>[
    (
      'permission',
      PlatformException(code: 'camera_access_denied'),
      PrescriptionOcrFailure.permission,
    ),
    ('plugin', MissingPluginException(), PrescriptionOcrFailure.unavailable),
    ('file', const FileSystemException('private path'), PrescriptionOcrFailure.imageRead),
    ('malformed', TypeError(), PrescriptionOcrFailure.invalidResult),
    ('unexpected', Exception('private OCR text'), PrescriptionOcrFailure.unexpected),
  ]) {
    test('${entry.$1} is classified and capture is deleted', () async {
      final dir = await Directory.systemTemp.createTemp('yakri-ocr-failure-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/capture.jpg')..writeAsBytesSync([1]);
      final repo = DevicePrescriptionOcrRepository(
        picker: _Picker(XFile(file.path)),
        recognizer: _ProblemRecognizer(entry.$2),
      );
      await expectLater(
        repo.captureAndRecognize(),
        throwsA(
          isA<PrescriptionOcrException>()
              .having((e) => e.reason, 'reason', entry.$3)
              .having((e) => e.message.contains('private'), 'no raw detail', isFalse),
        ),
      );
      expect(await file.exists(), isFalse);
    });
  }
  test('timeout removes original and ignores late recognition', () async {
    final dir = await Directory.systemTemp.createTemp('yakri-ocr-timeout-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/capture.jpg')..writeAsBytesSync([1]);
    final repo = DevicePrescriptionOcrRepository(
      picker: _Picker(XFile(file.path)),
      recognizer: _SlowRecognizer(),
      recognitionTimeout: const Duration(milliseconds: 1),
    );
    await expectLater(
      repo.captureAndRecognize(),
      throwsA(
        isA<PrescriptionOcrException>().having(
          (e) => e.reason,
          'reason',
          PrescriptionOcrFailure.timeout,
        ),
      ),
    );
    expect(await file.exists(), isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 25));
  });
  test('duplicate capture is blocked and busy state resets', () async {
    final dir = await Directory.systemTemp.createTemp('yakri-ocr-busy-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/capture.jpg')..writeAsBytesSync([1]);
    final picker = _Picker(XFile(file.path));
    final repo = DevicePrescriptionOcrRepository(picker: picker, recognizer: _SlowRecognizer());
    final first = repo.captureAndRecognize();
    await expectLater(
      repo.captureAndRecognize(),
      throwsA(
        isA<PrescriptionOcrException>().having(
          (e) => e.reason,
          'reason',
          PrescriptionOcrFailure.busy,
        ),
      ),
    );
    await first;
    expect(await file.exists(), isFalse);
    picker.image = null;
    expect(await repo.captureAndRecognize(), isNull);
  });
}

class _Picker extends ImagePicker {
  _Picker(this.image);
  XFile? image;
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

class _ProblemRecognizer extends PrescriptionTextRecognizer {
  _ProblemRecognizer(this.problem);
  final Object problem;
  @override
  Future<List<String>> recognizeLines(String imagePath) async => throw problem;
}

class _SlowRecognizer extends PrescriptionTextRecognizer {
  @override
  Future<List<String>> recognizeLines(String imagePath) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return ['타이레놀정 500mg'];
  }
}
