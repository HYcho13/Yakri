import 'package:yakri_patient/domain/models/pharmacy_response.dart';

class SortPharmacyResponsesByDistance {
  const SortPharmacyResponsesByDistance();

  List<PharmacyResponse> call(Iterable<PharmacyResponse> responses) {
    final sorted = responses.toList()
      ..sort((left, right) {
        final distanceOrder = left.distanceMeters.compareTo(
          right.distanceMeters,
        );
        if (distanceOrder != 0) return distanceOrder;
        return left.name.compareTo(right.name);
      });
    return List.unmodifiable(sorted);
  }
}
