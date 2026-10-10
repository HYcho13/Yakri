import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';

class UnavailableLocationRepository implements LocationRepository {
  const UnavailableLocationRepository();

  @override
  Future<List<LocationSearchResult>> searchPlaces(String query) => Future.error(
    const LocationRepositoryException(
      LocationFailureReason.unavailable,
      '장소 검색을 사용할 수 없어요.',
    ),
  );

  @override
  Future<EphemeralLocation> currentLocation() => Future.error(
    const LocationRepositoryException(
      LocationFailureReason.unavailable,
      '이 환경에서는 현재 위치를 사용할 수 없어요. 주소를 입력해 주세요.',
    ),
  );

  @override
  Future<EphemeralLocation> locationFromAddress(String address) => Future.error(
    const LocationRepositoryException(
      LocationFailureReason.unavailable,
      '주소 검색을 사용할 수 없어요.',
    ),
  );

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}
}
