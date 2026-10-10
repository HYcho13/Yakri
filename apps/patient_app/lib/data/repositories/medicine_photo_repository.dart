import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:yakri_patient/domain/models/medicine_photo.dart';

abstract interface class MedicinePhotoRepository {
  Future<MedicinePhotoIndex> load();
}

class AssetMedicinePhotoRepository implements MedicinePhotoRepository {
  const AssetMedicinePhotoRepository();
  static Future<MedicinePhotoIndex>? _cached;
  @override
  Future<MedicinePhotoIndex> load() => _cached ??= _read();
  static Future<MedicinePhotoIndex> _read() async {
    try {
      final data = jsonDecode(
        await rootBundle.loadString('assets/data/medicine_photos.json'),
      ) as Map<String, dynamic>;
      final packages = jsonDecode(
        await rootBundle.loadString('assets/data/medicine_package_photos.json'),
      ) as Map<String, dynamic>;
      final byItem = <String, List<Map<String, dynamic>>>{};
      for (final raw in packages['items'] as List) {
        final entry = Map<String, dynamic>.from(raw as Map);
        if (MedicinePackagePhoto.tryParse(entry) == null) continue;
        byItem.putIfAbsent(entry['itemSeq'] as String, () => []).add(entry);
      }
      return MedicinePhotoIndex(
        (data['items'] as List).map((item) {
          final entry = Map<String, dynamic>.from(item as Map);
          return MedicinePhoto.fromMap({
            ...entry,
            'packagePhotos': byItem[entry['itemSeq']] ?? const [],
          });
        }).toList(),
        verifiedAt: data['verifiedAt'] as String,
      );
    } catch (_) {
      _cached = null;
      rethrow;
    }
  }
}
