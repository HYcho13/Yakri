import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:yakri_patient/data/repositories/prescription_ocr_repository.dart';
import 'package:yakri_patient/data/services/prescription_text_recognizer.dart';
import 'package:yakri_patient/domain/models/prescription_scan.dart';

class PrescriptionTextSanitizer {
  const PrescriptionTextSanitizer();

  static final _sensitivePatterns = <RegExp>[
    RegExp(r'\d{6}\s*-\s*\d{7}'),
    RegExp(r'\b01[016789][\s-]?\d{3,4}[\s-]?\d{4}\b'),
    RegExp(r'환자\s*명|성\s*명|주민\s*(?:등록)?\s*번호|생년\s*월일'),
    RegExp(r'주소|전화\s*번호|휴대\s*전화|질병\s*분류|진단\s*명'),
  ];
  static final _medicinePattern = RegExp(
    r'(?:정|캡슐|캅셀|시럽|현탁액|액|산|과립|주사|주|크림|연고|겔|점안액|점이액|패치|mg|㎎|g|mcg|μg|ml|mL)',
    caseSensitive: false,
  );
  static final _directionPattern = RegExp(
    r'(?:1일|일\s*\d+\s*회|식전|식후|취침|투약|용법|용량|조제|총\s*투여)',
  );

  PrescriptionScanResult sanitize(Iterable<String> lines) {
    final medicines = <String>[];
    var redacted = 0;
    for (final raw in lines) {
      final line = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (line.isEmpty) continue;
      if (_sensitivePatterns.any((pattern) => pattern.hasMatch(line))) {
        redacted++;
        continue;
      }
      if (line.length < 2 || line.length > 120) continue;
      if (!_medicinePattern.hasMatch(line) || _directionPattern.hasMatch(line)) continue;
      final normalized = line.replaceFirst(RegExp(r'^\d+[.)]\s*'), '').trim();
      if (normalized.isNotEmpty && !medicines.contains(normalized)) {
        medicines.add(normalized);
      }
      if (medicines.length == 20) break;
    }
    return PrescriptionScanResult(
      medicineNames: medicines,
      redactedLineCount: redacted,
    );
  }
}

class DevicePrescriptionOcrRepository implements PrescriptionOcrRepository {
  DevicePrescriptionOcrRepository({
    ImagePicker? picker,
    this._recognizer = const PrescriptionTextRecognizer(),
    this._sanitizer = const PrescriptionTextSanitizer(),
  }) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  final PrescriptionTextRecognizer _recognizer;
  final PrescriptionTextSanitizer _sanitizer;

  @override
  Future<PrescriptionScanResult?> captureAndRecognize() async {
    final image = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 2048,
      imageQuality: 92,
      requestFullMetadata: false,
    );
    if (image == null) return null;

    try {
      final lines = await _recognizer.recognizeLines(image.path);
      return _sanitizer.sanitize(lines);
    } on PlatformException {
      throw const PrescriptionOcrException(
        '처방전 글자를 판독하지 못했어요. 밝은 곳에서 다시 촬영해 주세요.',
      );
    } on MissingPluginException {
      throw const PrescriptionOcrException(
        '이 기기에서는 처방전 촬영을 사용할 수 없어요.',
      );
    } finally {
      try {
        await File(image.path).delete();
      } catch (_) {
        // The picker may already have reclaimed its temporary capture file.
      }
    }
  }
}
