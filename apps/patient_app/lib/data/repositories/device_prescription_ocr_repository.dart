import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:yakri_patient/data/repositories/prescription_ocr_repository.dart';
import 'package:yakri_patient/data/services/prescription_text_recognizer.dart';
import 'package:yakri_patient/data/services/prescription_private_preview.dart';
import 'package:yakri_patient/data/services/medicine_bag_text_sanitizer.dart';
import 'package:yakri_patient/domain/models/prescription_scan.dart';

class PrescriptionTextSanitizer {
  const PrescriptionTextSanitizer();

  static final _sensitivePatterns = <RegExp>[
    RegExp(r'\d{6}\s*[-–]?\s*\d{7,8}'),
    RegExp(r'\b\d{6}\s*[1-4]\d{6}\b'),
    RegExp(r'\b01[016789][\s-]?\d{3,4}[\s-]?\d{4}\b'),
    RegExp(r'[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}'),
    RegExp(r'환자\s*명|피보험자|성\s*명|주민\s*(?:등록)?\s*번호|생년\s*월일'),
    RegExp(r'주소|전화\s*번호|휴대\s*전화|전자\s*우편|팩스\s*번호|질병\s*분류|진단\s*명|병록\s*번호|등록\s*번호'),
    RegExp(r'병원|의원|약국|의사\s*명|면허\s*번호|요양\s*기관\s*기호|발급\s*연월일|처방\s*전\s*교부\s*번호'),
  ];
  static final _medicinePattern = RegExp(
    r'[가-힣A-Za-z0-9]+(?:정|캡슐|캅셀|시럽|현탁액|액|산|과립|주사|주|크림|연고|겔|점안액|점이액|패치)(?=$|\s|\d)',
    caseSensitive: false,
  );
  static final _addressPatterns = <RegExp>[
    RegExp(r'(?:서울|부산|대구|인천|광주|대전|울산|세종)(?:특별시|광역시|특별자치시)?\s+\S+(?:구|군|시)(?:\s|$)'),
    RegExp(r'\S+(?:대로|로|길)\s*\d+(?:-\d+)?'),
    RegExp(r'\S+(?:동|읍|면|리)\s+\d+(?:-\d+)?'),
    RegExp(r'\d+\s*동\s*\d+\s*호'),
    RegExp(r'\S+(?:아파트|빌딩|상가)(?:\s|$)'),
  ];
  static final _directionPattern = RegExp(
    r'(?:1일|일\s*\d+\s*회|식전|식후|취침|투약|용법|용량|조제|총\s*투여|\d+\s*회\s*복용)',
  );
  static final _nonMedicinePattern = RegExp(
    r'^(?:처방|약품명|의약품|제품명|성분명|투여|수량|일수|보험|본인부담|진료|발행|교부|유효기간|환자)',
  );
  static final _medicineTableStart = RegExp(r'처방\s*의약품의\s*명칭');
  static final _medicineTableEnd = RegExp(
    r'조제시\s*참고|주사제\s*처방|사용\s*기간|의약품\s*조제내역|교부일로부터',
  );
  static final _medicineTableHeader = RegExp(
    r'^(?:투약량|투약일수|투여횟수|총\s*투약일수|용법|명칭|1회|1일|종)$',
  );
  static final _bareMedicineInTable = RegExp(r'^[가-힣]{4,20}$');

  PrescriptionScanResult sanitize(Iterable<String> lines) {
    final source = lines.toList();
    final hasMedicineTable = source.any(_medicineTableStart.hasMatch);
    final medicines = <String>[];
    var redacted = 0;
    var inMedicineTable = false;
    for (final raw in source) {
      final line = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (line.isEmpty) continue;
      if (_medicineTableStart.hasMatch(line)) {
        inMedicineTable = true;
        continue;
      }
      if (_medicineTableEnd.hasMatch(line)) inMedicineTable = false;
      if (_sensitivePatterns.any((pattern) => pattern.hasMatch(line)) ||
          _addressPatterns.any((pattern) => pattern.hasMatch(line))) {
        redacted++;
        continue;
      }
      if (hasMedicineTable && !inMedicineTable) continue;
      if (line.length < 2 || line.length > 120 || _nonMedicinePattern.hasMatch(line)) continue;
      final candidate = line
          .replaceFirst(RegExp(r'^\d+[.)]\s*'), '')
          .split(_directionPattern)
          .first
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      // A leading personal name beside a product is ambiguous: discard the line.
      if (RegExp(r'^[가-힣]{2,4}\s+[가-힣A-Za-z0-9]{2,}(?:정|캡슐|시럽)').hasMatch(candidate)) {
        redacted++;
        continue;
      }
      if (!_medicinePattern.hasMatch(candidate) &&
          !(inMedicineTable &&
              !_medicineTableHeader.hasMatch(candidate) &&
              _bareMedicineInTable.hasMatch(candidate))) {
        continue;
      }
      final normalized = candidate.replaceAll(RegExp(r'[,;|]+$'), '').trim();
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
    PrescriptionTextRecognizer? recognizer,
    PrescriptionTextSanitizer? sanitizer,
    MedicineBagTextSanitizer? medicineBagSanitizer,
    PrescriptionPrivatePreview? privatePreview,
    this.recognitionTimeout = const Duration(seconds: 30),
  }) : _picker = picker ?? ImagePicker(),
       _recognizer = recognizer ?? const PrescriptionTextRecognizer(),
       _sanitizer = sanitizer ?? const PrescriptionTextSanitizer(),
       _medicineBagSanitizer = medicineBagSanitizer ?? const MedicineBagTextSanitizer(),
       _privatePreview = privatePreview ?? const PrescriptionPrivatePreview();

  final Duration recognitionTimeout;
  bool _capturing = false;
  final ImagePicker _picker;
  final PrescriptionTextRecognizer _recognizer;
  final PrescriptionTextSanitizer _sanitizer;
  final MedicineBagTextSanitizer _medicineBagSanitizer;
  final PrescriptionPrivatePreview _privatePreview;

  @override
  Future<PrescriptionScanResult?> captureAndRecognize({
    MedicineScanSource source = MedicineScanSource.prescription,
  }) async {
    if (_capturing) {
      throw const PrescriptionOcrException(
        '이미 촬영한 문서를 확인하고 있어요. 잠시 기다려 주세요.',
        reason: PrescriptionOcrFailure.busy,
      );
    }
    _capturing = true;
    XFile? image;
    try {
      image = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 2048,
        imageQuality: 92,
        requestFullMetadata: false,
      );
      if (image == null) return null;
      final lines = await _recognizer.recognizeLines(image.path).timeout(recognitionTimeout);
      final sanitized = source == MedicineScanSource.medicineBag
          ? _medicineBagSanitizer.sanitize(lines, sanitizeBase: _sanitizer.sanitize)
          : _sanitizer.sanitize(lines);
      Uint8List? obscuredPreview;
      try {
        obscuredPreview = await _privatePreview.obscure(
          await File(image.path).readAsBytes(),
        );
      } catch (_) {
        // A failed preview must never fall back to the unmasked capture.
      }
      return PrescriptionScanResult(
        medicineNames: sanitized.medicineNames,
        redactedLineCount: sanitized.redactedLineCount,
        obscuredPreviewPng: obscuredPreview,
      );
    } on TimeoutException {
      throw const PrescriptionOcrException(
        '글자 인식 시간이 초과됐어요. 다시 촬영하거나 약품명을 직접 입력해 주세요.',
        reason: PrescriptionOcrFailure.timeout,
      );
    } on PlatformException catch (error) {
      final denied = {
        'camera_access_denied',
        'camera_access_restricted',
        'camera_access_denied_without_prompt',
        'camera_permission_denied',
      }.contains(error.code.toLowerCase());
      throw PrescriptionOcrException(
        denied
            ? '카메라 권한이 필요해요. 기기 설정에서 허용하거나 약품명을 직접 입력해 주세요.'
            : '문서의 글자를 판독하지 못했어요. 밝은 곳에서 다시 촬영하거나 직접 입력해 주세요.',
        reason: denied ? PrescriptionOcrFailure.permission : PrescriptionOcrFailure.recognition,
      );
    } on MissingPluginException {
      throw const PrescriptionOcrException(
        '이 기기에서는 문서 촬영을 사용할 수 없어요. 약품명을 직접 입력해 주세요.',
        reason: PrescriptionOcrFailure.unavailable,
      );
    } on FileSystemException {
      throw const PrescriptionOcrException(
        '촬영 파일을 읽지 못했어요. 다시 촬영하거나 직접 입력해 주세요.',
        reason: PrescriptionOcrFailure.imageRead,
      );
    } on TypeError {
      throw const PrescriptionOcrException(
        '인식 결과를 처리하지 못했어요. 다시 촬영하거나 직접 입력해 주세요.',
        reason: PrescriptionOcrFailure.invalidResult,
      );
    } on Exception {
      throw const PrescriptionOcrException(
        '문서 인식을 완료하지 못했어요. 다시 촬영하거나 직접 입력해 주세요.',
        reason: PrescriptionOcrFailure.unexpected,
      );
    } finally {
      _capturing = false;
      if (image != null) {
        final temporaryImage = File(image.path);
        try {
          if (await temporaryImage.exists()) await temporaryImage.delete();
        } on FileSystemException {
          throw const PrescriptionOcrException(
            '촬영 임시파일을 삭제하지 못했어요. 기기 저장 공간과 권한을 확인한 뒤 다시 시도해 주세요.',
            reason: PrescriptionOcrFailure.cleanup,
          );
        }
      }
    }
  }
}
