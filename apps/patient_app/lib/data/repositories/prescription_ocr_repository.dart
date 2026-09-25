import 'package:yakri_patient/domain/models/prescription_scan.dart';

abstract interface class PrescriptionOcrRepository {
  Future<PrescriptionScanResult?> captureAndRecognize();
}

class PrescriptionOcrException implements Exception {
  const PrescriptionOcrException(this.message);

  final String message;

  @override
  String toString() => message;
}
