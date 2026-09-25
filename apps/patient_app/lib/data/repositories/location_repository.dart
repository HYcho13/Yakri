import 'package:yakri_patient/domain/models/inquiry.dart';

enum LocationFailureReason {
  serviceDisabled,
  denied,
  deniedForever,
  addressNotFound,
  unavailable,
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

  Future<EphemeralLocation> locationFromAddress(String address);

  Future<void> openAppSettings();

  Future<void> openLocationSettings();
}
