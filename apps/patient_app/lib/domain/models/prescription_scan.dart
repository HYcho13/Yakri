import 'dart:typed_data';

class PrescriptionScanResult {
  PrescriptionScanResult({
    required List<String> medicineNames,
    required this.redactedLineCount,
    this.obscuredPreviewPng,
  }) : medicineNames = List.unmodifiable(medicineNames);

  final List<String> medicineNames;
  final int redactedLineCount;
  final Uint8List? obscuredPreviewPng;
}
