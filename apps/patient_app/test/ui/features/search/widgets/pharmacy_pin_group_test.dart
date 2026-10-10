import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/features/search/widgets/pharmacy_pin_group.dart';

ProjectedPharmacy point(String id, double x) => (
  pharmacy: InquiryPharmacy(id: id, displayName: id, address: '주소', distanceMeters: 0),
  position: Offset(x, 0),
);
void main() {
  test('nearby pins group without dropping pharmacies or merging distant ones', () {
    final groups = groupPharmacyPins([point('b', 20), point('far', 200), point('a', 0)]);
    expect(groups.length, 2);
    expect(groups.first.entries.map((e) => e.pharmacy.id), ['a', 'b']);
    expect(groups.first.center, const Offset(10, 0));
    expect(groups.expand((g) => g.entries).map((e) => e.pharmacy.id).toSet(), {'a', 'b', 'far'});
  });
  test('zoom separation reveals individual pins and long chains do not collapse', () {
    expect(groupPharmacyPins([point('a', 0), point('b', 60)]).length, 2);
    final groups = groupPharmacyPins([point('a', 0), point('b', 30), point('c', 60)]);
    expect(groups.length, 2);
  });
}
