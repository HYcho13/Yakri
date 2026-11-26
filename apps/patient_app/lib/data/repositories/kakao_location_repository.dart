import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/device_location_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';

/// Keeps the Kakao REST key on the server; only search text reaches the function.
class KakaoLocationRepository implements LocationRepository, LocationPermissionReader {
  const KakaoLocationRepository(this._device, this._client);

  final DeviceLocationRepository _device;
  final SupabaseClient _client;

  @override
  Future<bool> hasLocationPermission() => _device.hasLocationPermission();

  @override
  Future<EphemeralLocation> currentLocation() => _device.currentLocation();

  @override
  Future<EphemeralLocation> locationFromAddress(String address) =>
      _device.locationFromAddress(address);

  @override
  Future<void> openAppSettings() => _device.openAppSettings();

  @override
  Future<void> openLocationSettings() => _device.openLocationSettings();

  @override
  Future<List<LocationSearchResult>> searchPlaces(String query) async {
    try {
      return await _searchOnServer(query);
    } on LocationRepositoryException catch (error) {
      if (error.reason != LocationFailureReason.unavailable) rethrow;
      try {
        return await _device.searchPlaces(query);
      } on LocationRepositoryException {
        throw error;
      }
    }
  }

  Future<List<LocationSearchResult>> _searchOnServer(String query) async {
    final normalized = query.trim();
    if (normalized.length < 2) {
      throw const LocationRepositoryException(
        LocationFailureReason.addressNotFound,
        '두 글자 이상 입력해 주세요.',
      );
    }
    try {
      final response = await _client.functions
          .invoke(
            'place-search',
            method: HttpMethod.get,
            queryParameters: {'query': normalized},
          )
          .timeout(const Duration(seconds: 12));
      final body = Map<String, dynamic>.from(response.data as Map);
      final rows = body['items'];
      if (rows is! List) throw const FormatException('invalid result');
      return rows
          .map((row) {
            final item = Map<String, dynamic>.from(row as Map);
            final latitude = (item['latitude'] as num).toDouble();
            final longitude = (item['longitude'] as num).toDouble();
            if (latitude < 33 || latitude > 39 || longitude < 124 || longitude > 132) {
              throw const FormatException('out of bounds');
            }
            return LocationSearchResult(
              name: item['name'] as String,
              address: item['address'] as String,
              category: item['category'] as String,
              location: EphemeralLocation(latitude: latitude, longitude: longitude),
            );
          })
          .toList(growable: false);
    } on FunctionException catch (error) {
      final details = error.details;
      if (details is Map && details['code'] == 'not_configured') {
        throw const LocationRepositoryException(
          LocationFailureReason.unavailable,
          '장소 검색 API 키를 설정해야 해요.',
        );
      }
      throw const LocationRepositoryException(
        LocationFailureReason.unavailable,
        '장소 검색에 연결하지 못했어요. 잠시 후 다시 시도해 주세요.',
      );
    } catch (_) {
      throw const LocationRepositoryException(
        LocationFailureReason.unavailable,
        '장소 검색 결과를 불러오지 못했어요. 다시 시도해 주세요.',
      );
    }
  }
}
