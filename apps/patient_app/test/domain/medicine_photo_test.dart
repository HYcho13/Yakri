import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/medicine_photo.dart';

void main() {
  const photo = MedicinePhoto(
    itemSeq: '202000001',
    name: '검증정 500mg',
    manufacturer: '제조사',
    imageUrl: '',
    insuranceCodes: ['123456789'],
  );
  test('automatic photo lookup requires one exact official insurance code', () {
    final index = MedicinePhotoIndex([photo]);
    expect(index.byInsuranceCode('123456789'), same(photo));
    expect(index.byInsuranceCode('8801234567890'), isNull);
    expect(index.byInsuranceCode('검증정 500mg'), isNull);
    expect(MedicinePhotoIndex([photo, photo]).byInsuranceCode('123456789'), isNull);
  });
  test('name lookup returns separate candidates without selecting an identity', () {
    final index = MedicinePhotoIndex([photo]);
    expect(index.search('검 증 정'), [photo]);
    expect(index.search('검'), isEmpty);
    expect(index.search('검증정 100mg'), isEmpty);
  });
}
