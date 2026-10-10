import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/medicine_photo.dart';

void main() {
  Map<String, dynamic> package() => {
    'itemSeq': '200000001',
    'imageUrl': 'https://manufacturer.example/box.png',
    'sourceUrl': 'https://manufacturer.example/product',
    'rightsEvidence': 'written permission reference',
    'reviewedAt': '2026-09-26',
    'packageLabel': '500mg · 10정',
    'width': 1000,
    'height': 800,
    'crop': [0.1, 0.1, 0.8, 0.8],
  };
  test('reviewed package preserves source and normalized crop', () {
    final photo = MedicinePackagePhoto.tryParse(package())!;
    expect(photo.crop, [0.1, 0.1, 0.8, 0.8]);
    expect(photo.width, 1000);
    expect(photo.packageLabel, '500mg · 10정');
  });
  test('missing rights, insecure URLs and crop outside image are rejected', () {
    for (final patch in [
      {'rightsEvidence': ''},
      {'imageUrl': 'http://example.com/box.png'},
      {'imageUrl': 'https://user:secret@example.com/box.png'},
      {
        'crop': [0.8, 0, 0.4, 1],
      },
      {
        'crop': [0, 0, 0, 1],
      },
      {'width': 0},
      {'reviewedAt': ''},
    ]) {
      expect(MedicinePackagePhoto.tryParse({...package(), ...patch}), isNull);
    }
  });
  test('package for another exact item code is excluded', () {
    final item = MedicinePhoto.fromMap({
      'itemSeq': '200000002',
      'name': '약',
      'manufacturer': '제조사',
      'imageUrl': '',
      'insuranceCodes': <String>[],
      'packagePhotos': [package()],
    });
    expect(item.packagePhotos, isEmpty);
  });
}
