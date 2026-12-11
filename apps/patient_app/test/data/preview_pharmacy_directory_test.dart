import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/preview_repositories.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';

void main() {
  test('예시 약국은 반경 안만, 가까운 순으로, 전화번호 없이 돌려준다', () async {
    const repository = PreviewPharmacyDirectoryRepository();
    const here = EphemeralLocation(latitude: 36.3275, longitude: 127.4273);
    final within1km = await repository.fetchNearbyDirectory(location: here, radiusMeters: 1000);
    final within3km = await repository.fetchNearbyDirectory(location: here, radiusMeters: 3000);
    expect(within1km.map((p) => p.distanceMeters), [180, 420, 650, 880]);
    expect(within3km, hasLength(8));
    for (final pharmacy in within3km) {
      expect(pharmacy.displayName, contains('(예시)'));
      expect(pharmacy.phoneNumber, isNull);
      expect(pharmacy.hasMapLocation, isTrue);
      expect((pharmacy.latitude! - here.latitude).abs(), lessThan(.03));
    }
    expect(within1km.first.address, '고른 위치에서 북동쪽 · 예시 위치');
  });
}
