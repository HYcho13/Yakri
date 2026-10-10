import 'dart:typed_data';

/// Decodes the public pharmacy geography, never a patient's location.
({double latitude, double longitude})? decodePharmacyCoordinates(Object? value) {
  double? latitude;
  double? longitude;
  if (value is Map && value['type'] == 'Point') {
    final coordinates = value['coordinates'];
    if (coordinates is List &&
        coordinates.length == 2 &&
        coordinates[0] is num &&
        coordinates[1] is num) {
      longitude = (coordinates[0] as num).toDouble();
      latitude = (coordinates[1] as num).toDouble();
    }
  } else if (value is String) {
    // PostgREST serializes PostGIS geography as an EWKB hexadecimal point.
    final hex = value.startsWith('\\x') ? value.substring(2) : value;
    if (!RegExp(r'^[0-9a-fA-F]{50}$').hasMatch(hex)) return null;
    final bytes = Uint8List.fromList([
      for (var i = 0; i < hex.length; i += 2) int.parse(hex.substring(i, i + 2), radix: 16),
    ]);
    if (bytes[0] != 0 && bytes[0] != 1) return null;
    final endian = bytes[0] == 1 ? Endian.little : Endian.big;
    final data = ByteData.sublistView(bytes);
    // Only 2D POINT with the expected WGS84 SRID is accepted.
    if (data.getUint32(1, endian) != 0x20000001 || data.getUint32(5, endian) != 4326) return null;
    longitude = data.getFloat64(9, endian);
    latitude = data.getFloat64(17, endian);
  }
  if (latitude == null ||
      longitude == null ||
      !latitude.isFinite ||
      !longitude.isFinite ||
      latitude < -90 ||
      latitude > 90 ||
      longitude < -180 ||
      longitude > 180) {
    return null;
  }
  return (latitude: latitude, longitude: longitude);
}
