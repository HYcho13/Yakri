import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/pharmacy_response.dart';
import 'package:yakri_patient/domain/use_cases/sort_pharmacy_responses_by_distance.dart';

void main() {
  test('sorts repository responses by distance without mutating the source', () {
    const far = PharmacyResponse(
      name: '먼약국',
      distanceMeters: 1400,
      respondedMinutesAgo: 1,
      status: PharmacyResponseStatus.originalAvailable,
    );
    const near = PharmacyResponse(
      name: '가까운약국',
      distanceMeters: 250,
      respondedMinutesAgo: 5,
      status: PharmacyResponseStatus.checkNeeded,
    );
    const middle = PharmacyResponse(
      name: '중간약국',
      distanceMeters: 800,
      respondedMinutesAgo: 3,
      status: PharmacyResponseStatus.consultationAvailable,
    );
    final source = [far, near, middle];

    final result = const SortPharmacyResponsesByDistance()(source);

    expect(result.map((item) => item.name), [
      '가까운약국',
      '중간약국',
      '먼약국',
    ]);
    expect(source, [far, near, middle]);
    expect(() => result.add(far), throwsUnsupportedError);
  });
}
