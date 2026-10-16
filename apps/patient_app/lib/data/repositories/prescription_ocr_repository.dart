import 'package:yakri_patient/domain/models/prescription_scan.dart';

abstract interface class PrescriptionOcrRepository {
  Future<PrescriptionScanResult?> captureAndRecognize({
    MedicineScanSource source = MedicineScanSource.prescription,
  });
}

enum MedicineScanSource { prescription, medicineBag }

enum PrescriptionOcrFailure {
  permission,
  unavailable,
  timeout,
  imageRead,
  invalidResult,
  recognition,
  cleanup,
  busy,
  unexpected,
}

class PrescriptionOcrException implements Exception {
  const PrescriptionOcrException(this.message, {this.reason = PrescriptionOcrFailure.unexpected});

  final String message;
  final PrescriptionOcrFailure reason;

  @override
  String toString() => message;
}
