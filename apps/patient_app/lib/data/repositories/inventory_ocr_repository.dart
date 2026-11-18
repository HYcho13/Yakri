import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:yakri_patient/data/services/inventory_ocr_parser.dart';
import 'package:yakri_patient/data/services/prescription_text_recognizer.dart';
import 'package:yakri_patient/domain/models/inventory_ocr_draft.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';

abstract interface class InventoryOcrRepository {
  Future<InventoryOcrDraft?> recognize({bool camera = false});
}

/// OCR uses the existing on-device Apple Vision/ML Kit channel. No original
/// image or raw text is submitted to the inventory server.
class DeviceInventoryOcrRepository implements InventoryOcrRepository {
  DeviceInventoryOcrRepository({
    ImagePicker? picker,
    PrescriptionTextRecognizer? recognizer,
    this.timeout = const Duration(seconds: 30),
  }) : _picker = picker ?? ImagePicker(),
       _recognizer = recognizer ?? const PrescriptionTextRecognizer();
  final ImagePicker _picker;
  final PrescriptionTextRecognizer _recognizer;
  final Duration timeout;
  bool _busy = false;

  @override
  Future<InventoryOcrDraft?> recognize({bool camera = false}) async {
    if (_busy) throw const InventoryException('이미 재고표를 인식하고 있어요. 잠시 기다려 주세요.');
    _busy = true;
    Directory? temporary;
    XFile? cameraCapture;
    try {
      final image = await _picker.pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 3000,
        imageQuality: 95,
        requestFullMetadata: false,
      );
      if (image == null) return null;
      if (camera) cameraCapture = image;
      if (await image.length() > 12 * 1024 * 1024) {
        throw const InventoryException('이미지는12MB 이하로 선택해 주세요.');
      }
      temporary = await Directory.systemTemp.createTemp('yakri_stock_ocr_');
      final extension = image.path.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
      final copy = await File(image.path).copy('${temporary.path}/stock.$extension');
      final lines = await _recognizer.recognizeInventoryLines(copy.path).timeout(timeout);
      return InventoryOcrDraft(
        rows: parseInventoryOcrLines(lines),
        previewBytes: await copy.readAsBytes(),
      );
    } on InventoryException {
      rethrow;
    } on TimeoutException {
      throw const InventoryException('재고표 인식 시간이 초과됐어요. 표를 나눠 촬영하거나 CSV로 가져와 주세요.');
    } on MissingPluginException {
      throw const InventoryException('이 기기에서는 재고표 인식을 사용할 수 없어요. CSV로 가져와 주세요.');
    } on PlatformException catch (error) {
      final permission = error.code.contains('denied') || error.code.contains('restricted');
      throw InventoryException(
        permission
            ? '사진 또는 카메라 권한을 확인해 주세요. CSV 가져오기도 이용할 수 있어요.'
            : '재고표를 인식하지 못했어요. 밝은 곳에서 다시 촬영하거나 CSV를 이용해 주세요.',
      );
    } on Exception {
      throw const InventoryException('재고표 파일을 읽지 못했어요. 다른 이미지를 선택해 주세요.');
    } finally {
      _busy = false;
      var cleanupFailed = false;
      if (temporary != null) {
        try {
          if (await temporary.exists()) await temporary.delete(recursive: true);
        } on FileSystemException {
          cleanupFailed = true;
        }
      }
      // Camera captures belong to the plugin cache. Gallery originals must
      // remain untouched; only our private copy is removed for gallery picks.
      if (cameraCapture != null) {
        try {
          final capture = File(cameraCapture.path);
          if (await capture.exists()) await capture.delete();
        } on FileSystemException {
          cleanupFailed = true;
        }
      }
      if (cleanupFailed) {
        throw const InventoryException('재고표 임시파일 정리에 실패했어요. 기기 저장 공간을 확인해 주세요.');
      }
    }
  }
}
