import 'package:yakri_patient/domain/models/pharmacy_response.dart';

abstract interface class PharmacyRepository {
  Future<List<PharmacyResponse>> requestAvailability(String medicineName);
}
