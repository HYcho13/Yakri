class MedicinePhoto {
  const MedicinePhoto({
    required this.itemSeq,
    required this.name,
    required this.manufacturer,
    required this.imageUrl,
    required this.insuranceCodes,
    this.photoStatus = 'pending',
    this.packagePhotos = const [],
  });
  factory MedicinePhoto.fromMap(Map<String, dynamic> map) => MedicinePhoto(
    itemSeq: map['itemSeq'] as String,
    name: map['name'] as String,
    manufacturer: map['manufacturer'] as String,
    imageUrl: map['imageUrl'] as String,
    insuranceCodes: List<String>.from(map['insuranceCodes'] as List),
    photoStatus: map['photoStatus'] as String? ?? 'pending',
    packagePhotos: List.unmodifiable(
      (map['packagePhotos'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MedicinePackagePhoto.tryParse)
          .whereType<MedicinePackagePhoto>()
          .where((photo) => photo.itemSeq == map['itemSeq']),
    ),
  );
  final String itemSeq, name, manufacturer, imageUrl, photoStatus;
  final List<String> insuranceCodes;
  final List<MedicinePackagePhoto> packagePhotos;
}

class MedicinePhotoIndex {
  MedicinePhotoIndex(List<MedicinePhoto> values, {this.verifiedAt = ''})
    : items = List.unmodifiable(values) {
    for (final item in items) {
      _byItem[item.itemSeq] = _byItem.containsKey(item.itemSeq) ? null : item;
      for (final code in item.insuranceCodes) {
        _byInsurance[code] = _byInsurance.containsKey(code) ? null : item;
      }
    }
    _names = items.map((item) => _normalize(item.name)).toList();
  }
  final List<MedicinePhoto> items;
  final String verifiedAt;
  final _byItem = <String, MedicinePhoto?>{};
  final _byInsurance = <String, MedicinePhoto?>{};
  late final List<String> _names;
  MedicinePhoto? byItemSeq(String code) => _byItem[code];
  MedicinePhoto? byInsuranceCode(String code) =>
      RegExp(r'^\d{9}$').hasMatch(code) ? _byInsurance[code] : null;
  static String _normalize(String value) => value
      .replaceAll(RegExp(r'\s+'), '')
      .toLowerCase()
      .replaceAll('밀리그람', '밀리그램')
      .replaceAllMapped(RegExp(r'(\d+(?:\.\d+)?)mg'), (match) => '${match[1]}밀리그램');
  List<MedicinePhoto> search(String query) {
    final normalized = _normalize(query);
    if (normalized.length < 2) return const [];
    final results = <MedicinePhoto>[];
    for (var i = 0; i < items.length && results.length < 50; i++) {
      if (_names[i].contains(normalized)) results.add(items[i]);
    }
    return results;
  }
}

/// Package photos must be manually reviewed for identity, rights and margin crop.
class MedicinePackagePhoto {
  const MedicinePackagePhoto._({
    required this.itemSeq,
    required this.imageUrl,
    required this.sourceUrl,
    required this.rightsEvidence,
    required this.reviewedAt,
    required this.packageLabel,
    required this.width,
    required this.height,
    required this.crop,
  });
  final String itemSeq, imageUrl, sourceUrl, rightsEvidence, reviewedAt, packageLabel;
  final int width, height;
  final List<double> crop;
  static MedicinePackagePhoto? tryParse(Map<String, dynamic> map) {
    bool https(Object? value) {
      final uri = value is String ? Uri.tryParse(value) : null;
      return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty && uri.userInfo.isEmpty;
    }

    bool text(Object? value) => value is String && value.trim().isNotEmpty;
    if (map['itemSeq'] is! String ||
        !RegExp(r'^\d{9}$').hasMatch(map['itemSeq'] as String) ||
        !https(map['imageUrl']) ||
        !https(map['sourceUrl']) ||
        !text(map['rightsEvidence']) ||
        !text(map['packageLabel']) ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(map['reviewedAt']?.toString() ?? '') ||
        map['width'] is! int ||
        map['height'] is! int ||
        (map['width'] as int) <= 0 ||
        (map['height'] as int) <= 0) {
      return null;
    }
    final raw = map['crop'] ?? [0, 0, 1, 1];
    if (raw is! List || raw.length != 4 || raw.any((v) => v is! num)) return null;
    final crop = raw.map((v) => (v as num).toDouble()).toList();
    if (crop.any((v) => !v.isFinite || v < 0 || v > 1) ||
        crop[2] <= 0 ||
        crop[3] <= 0 ||
        crop[0] + crop[2] > 1 ||
        crop[1] + crop[3] > 1) {
      return null;
    }
    return MedicinePackagePhoto._(
      itemSeq: map['itemSeq'] as String,
      imageUrl: map['imageUrl'] as String,
      sourceUrl: map['sourceUrl'] as String,
      rightsEvidence: map['rightsEvidence'] as String,
      reviewedAt: map['reviewedAt'] as String,
      packageLabel: map['packageLabel'] as String,
      width: map['width'] as int,
      height: map['height'] as int,
      crop: List.unmodifiable(crop),
    );
  }
}
