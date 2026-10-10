import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/services/pharmacy_coordinates.dart';

void main() {
  test('decodes actual PostgREST EWKB and GeoJSON with longitude first', () {
    final point = decodePharmacyCoordinates('0101000020E6100000344690EFF7C35F40BD8E386403954240')!;
    expect(point.latitude, closeTo(37.164166, 0.000001));
    expect(point.longitude, closeTo(127.0620078, 0.000001));
    expect(
      decodePharmacyCoordinates({
        'type': 'Point',
        'coordinates': [127.0, 37.0],
      }),
      (latitude: 37.0, longitude: 127.0),
    );
  });

  test('accepts big endian WGS84 and rejects wrong SRID, invalid and missing coordinates', () {
    final data = ByteData(25)
      ..setUint8(0, 0)
      ..setUint32(1, 0x20000001)
      ..setUint32(5, 4326)
      ..setFloat64(9, 127)
      ..setFloat64(17, 37);
    String hex() =>
        data.buffer.asUint8List().map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    expect(decodePharmacyCoordinates(hex()), (latitude: 37.0, longitude: 127.0));
    data.setUint32(5, 3857);
    expect(decodePharmacyCoordinates(hex()), isNull);
    for (final value in [
      null,
      '',
      'bad',
      {
        'type': 'Point',
        'coordinates': [181, 37],
      },
      {
        'type': 'Point',
        'coordinates': [127, double.nan],
      },
      {
        'type': 'Point',
        'coordinates': [127],
      },
    ]) {
      expect(decodePharmacyCoordinates(value), isNull);
    }
  });
}
