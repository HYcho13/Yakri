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

  @override
  Future<List<LocationSearchResult>> searchPlaces(String query) => Future.error(
    const LocationRepositoryException(
      LocationFailureReason.unavailable,
      '장소 검색 연결을 준비 중이에요. 잠시 후 다시 시도해 주세요.',
    ),
  );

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
