import 'package:flutter/services.dart';
import 'package:yakri_patient/data/services/inventory_ocr_geometry.dart';

const MethodChannel _defaultChannel = MethodChannel(
  'kr.ac.daelim.yakri/prescription_ocr',
);

/// 기기 내 글자 인식 플랫폼 채널 래퍼.
///
/// iOS는 Apple Vision, Android는 ML Kit으로 구현되어 있으며 둘 다 온디바이스로
/// 동작한다. 이미지가 서버로 전송되는 경로는 없다.
class PrescriptionTextRecognizer {
  const PrescriptionTextRecognizer({MethodChannel? channel})
    : _channel = channel ?? _defaultChannel;

  final MethodChannel _channel;

  /// 인식된 줄을 위에서 아래 순서로 반환한다. 인식 결과가 없으면 빈 목록.
  Future<List<String>> recognizeLines(String imagePath) async {
    final lines = await _channel.invokeListMethod<String>(
      'recognizeLines',
      <String, Object?>{'path': imagePath},
    );
    return lines ?? const <String>[];
  }

  /// Inventory-only geometry path. Legacy native builds fall back to original
  /// lines without changing prescription OCR behavior or guessing cell rows.
  Future<List<String>> recognizeInventoryLines(String imagePath) async {
    try {
      final blocks = await _channel.invokeListMethod<dynamic>(
        'recognizeInventoryBlocks',
        <String, Object?>{'path': imagePath},
      );
      return groupInventoryOcrBlocks(blocks ?? const []);
    } on MissingPluginException {
      return recognizeLines(imagePath);
    }
  }
}
