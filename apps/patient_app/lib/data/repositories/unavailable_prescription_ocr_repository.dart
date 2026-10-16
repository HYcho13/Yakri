import 'package:yakri_patient/data/repositories/prescription_ocr_repository.dart';
import 'package:yakri_patient/domain/models/prescription_scan.dart';

class UnavailablePrescriptionOcrRepository implements PrescriptionOcrRepository {
  const UnavailablePrescriptionOcrRepository();

  @override
  Future<PrescriptionScanResult?> captureAndRecognize({
    MedicineScanSource source = MedicineScanSource.prescription,
  }) => Future.error(
    const PrescriptionOcrException('이 기기에서는 문서 촬영을 사용할 수 없어요.'),
  );
}
