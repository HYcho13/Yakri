import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';

class DeviceLocationRepository
    implements LocationRepository, LocationPermissionReader, LocationPermissionPromptReader {
  DeviceLocationRepository({Geocoding? geocoding}) : _geocoding = geocoding;

  Geocoding? _geocoding;

  @override
  Future<bool> needsLocationPermissionPrompt() async =>
      await Geolocator.checkPermission() == LocationPermission.denied;

  @override
  Future<bool> hasLocationPermission() async {
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.whileInUse || permission == LocationPermission.always;
  }

  /// 서버 장소 검색이 없을 때 쓰는 기기 지도 검색(Android·iOS 기본 지오코더).
  ///
  /// 검색어만 기기의 지도 서비스로 가고, 키나 계정 정보는 쓰지 않는다.
  /// 한국 안의 결과만 남기고 최대 5개까지 돌려준다.
  @override
  Future<List<LocationSearchResult>> searchPlaces(String query) async {
    final normalized = query.trim();
    if (normalized.length < 2) {
      throw const LocationRepositoryException(
        LocationFailureReason.addressNotFound,
        '두 글자 이상 입력해 주세요.',
      );
    }
    final List<Location> matches;
    try {
      matches = await (_geocoding ??= Geocoding())
          .locationFromAddress(normalized)
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      throw const LocationRepositoryException(
        LocationFailureReason.addressNotFound,
        '장소를 찾지 못했어요. 동·역·건물 이름이나 도로명을 다시 확인해 주세요.',
      );
    }
    final results = <LocationSearchResult>[];
    for (final match in matches.take(5)) {
      if (match.latitude < 33 ||
          match.latitude > 39 ||
          match.longitude < 124 ||
          match.longitude > 132) {
        continue;
      }
      var address = normalized;
      try {
        final places = await (_geocoding ??= Geocoding())
            .placemarkFromCoordinates(match.latitude, match.longitude)
            .timeout(const Duration(seconds: 8));
        if (places.isNotEmpty) address = placemarkAddress(places.first) ?? normalized;
      } catch (_) {
        // 주소 문장을 못 만들어도 좌표는 쓸 수 있다.
      }
      results.add(
        LocationSearchResult(
          name: normalized,
          address: address,
          category: '기기 지도 검색',
          location: EphemeralLocation(latitude: match.latitude, longitude: match.longitude),
        ),
      );
    }
    if (results.isEmpty) {
      throw const LocationRepositoryException(
        LocationFailureReason.addressNotFound,
        '국내에서 맞는 장소를 찾지 못했어요. 지역 이름을 함께 입력해 주세요.',
      );
    }
    return results;
  }

  /// "대전광역시 중구 은행동 중앙로 164"처럼 큰 지역부터 이어 붙인다.
  static String? placemarkAddress(Placemark place) {
    final parts = <String>[];
    for (final part in [
      place.administrativeArea,
      place.locality,
      place.subLocality,
      place.thoroughfare,
      place.subThoroughfare,
    ]) {
      final value = part?.trim() ?? '';
      if (value.isNotEmpty && !parts.contains(value)) parts.add(value);
    }
    if (parts.isNotEmpty) return parts.join(' ');
    final street = place.street?.trim() ?? '';
    return street.isEmpty ? null : street;
  }

  @override
  Future<EphemeralLocation> currentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationRepositoryException(
        LocationFailureReason.serviceDisabled,
        '기기의 위치 서비스가 꺼져 있어요.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationRepositoryException(
        LocationFailureReason.deniedForever,
        '설정에서 Yakri의 위치 권한을 허용해 주세요.',
      );
    }
    if (permission == LocationPermission.denied) {
      throw const LocationRepositoryException(
        LocationFailureReason.denied,
        '위치 권한 없이도 주소를 입력해 계속할 수 있어요.',
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return EphemeralLocation(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      throw const LocationRepositoryException(
        LocationFailureReason.unavailable,
        '현재 위치를 확인하지 못했어요. 주소로 설정해 주세요.',
      );
    }
  }

  @override
  Future<EphemeralLocation> locationFromAddress(String address) async {
    final normalized = address.trim();
    if (normalized.isEmpty) {
      throw const LocationRepositoryException(
        LocationFailureReason.addressNotFound,
        '도로명이나 동 이름을 입력해 주세요.',
      );
    }
    if (kIsWeb && _geocoding == null) {
      throw const LocationRepositoryException(
        LocationFailureReason.unavailable,
        '웹에서는 검색 결과에서 장소를 선택해 주세요.',
      );
    }
    try {
      final geocoding = _geocoding ??= Geocoding(locale: const Locale('ko', 'KR'));
      final matches = await geocoding.locationFromAddress(normalized);
      if (matches.isEmpty) throw const FormatException('empty geocoding result');
      final first = matches.first;
      return EphemeralLocation(
        latitude: first.latitude,
        longitude: first.longitude,
      );
    } catch (_) {
      throw const LocationRepositoryException(
        LocationFailureReason.addressNotFound,
        '주소를 찾지 못했어요. 도로명과 건물 번호를 함께 입력해 주세요.',
      );
    }
  }

  @override
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  @override
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }
}
