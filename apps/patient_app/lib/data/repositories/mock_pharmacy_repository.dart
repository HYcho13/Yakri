import 'package:yakri_patient/data/repositories/pharmacy_repository.dart';
import 'package:yakri_patient/domain/models/pharmacy_response.dart';

class MockPharmacyRepository implements PharmacyRepository {
  const MockPharmacyRepository({this.delay = const Duration(milliseconds: 900)});

  final Duration delay;

  @override
  Future<List<PharmacyResponse>> requestAvailability(String medicineName) async {
    await Future<void>.delayed(delay);
    return const [
      PharmacyResponse(
        name: '대림메디약국',
        distanceMeters: 1100,
        respondedMinutesAgo: 6,
        status: PharmacyResponseStatus.checkNeeded,
      ),
      PharmacyResponse(
        name: '한길약국',
        distanceMeters: 420,
        respondedMinutesAgo: 2,
        status: PharmacyResponseStatus.originalAvailable,
      ),
      PharmacyResponse(
        name: '늘봄온누리약국',
        distanceMeters: 760,
        respondedMinutesAgo: 4,
        status: PharmacyResponseStatus.consultationAvailable,
      ),
    ];
  }
}
