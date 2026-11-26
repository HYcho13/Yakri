import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart';
import 'package:yakri_patient/data/repositories/device_location_repository.dart';

void main() {
  test('기기 지도 검색 주소는 큰 지역부터 중복 없이 이어 붙인다', () {
    const place = Placemark(
      administrativeArea: '대전광역시',
      locality: '중구',
      subLocality: '은행동',
      thoroughfare: '중앙로',
      subThoroughfare: '164',
      street: '대전광역시 중구 중앙로 164',
    );
    expect(DeviceLocationRepository.placemarkAddress(place), '대전광역시 중구 은행동 중앙로 164');
  });

  test('지역 정보가 없으면 도로 주소를 쓰고, 둘 다 없으면 null', () {
    expect(
      DeviceLocationRepository.placemarkAddress(const Placemark(street: '세종대로 110')),
      '세종대로 110',
    );
    expect(DeviceLocationRepository.placemarkAddress(const Placemark()), isNull);
  });
}
