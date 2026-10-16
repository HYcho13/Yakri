import 'package:yakri_patient/domain/models/inquiry.dart';

enum LocationFailureReason {
  serviceDisabled,
  denied,
  deniedForever,
  addressNotFound,
  unavailable,
}

class LocationSearchResult {
  const LocationSearchResult({
    required this.name,
    required this.address,
    required this.category,
    required this.location,
  });

  final String name;
  final String address;
  final String category;
  final EphemeralLocation location;
}

class LocationRepositoryException implements Exception {
  const LocationRepositoryException(this.reason, this.message);

  final LocationFailureReason reason;
  final String message;

  @override
  String toString() => message;
}

abstract interface class LocationRepository {
  Future<EphemeralLocation> currentLocation();

  Future<List<LocationSearchResult>> searchPlaces(String query);

  Future<EphemeralLocation> locationFromAddress(String address);

  Future<void> openAppSettings();

  Future<void> openLocationSettings();
}

/// Queries existing OS permission without displaying a permission request.
abstract interface class LocationPermissionReader {
  Future<bool> hasLocationPermission();
}

/// Whether OS permission is requestable when entering nearby search.
abstract interface class LocationPermissionPromptReader {
  Future<bool> needsLocationPermissionPrompt();
}
