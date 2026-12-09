abstract interface class PharmacyGuideRepository {
  Future<List<PharmacyGuideRecord>> lookupPharmacyGuide(
    String pharmacyName, {
    String? productCode,
  });
}

enum RecordedStock { available, zero, unknown }

class PharmacyGuideRecord {
  const PharmacyGuideRecord({
    required this.name,
    required this.address,
    required this.hours,
    required this.hoursConfirmedAt,
    required this.stock,
    required this.stockAsOf,
  });

  factory PharmacyGuideRecord.fromJson(Map<String, dynamic> json) {
    final stockAsOf = DateTime.tryParse(json['stock_as_of'] as String? ?? '');
    return PharmacyGuideRecord(
      name: json['name'] as String,
      address: json['address'] as String? ?? '',
      hours: json['hours'] as String?,
      hoursConfirmedAt: DateTime.tryParse(json['hours_confirmed_at'] as String? ?? ''),
      stock: stockAsOf == null
          ? RecordedStock.unknown
          : switch (json['stock_status']) {
              'recorded_available' => RecordedStock.available,
              'recorded_zero' => RecordedStock.zero,
              _ => RecordedStock.unknown,
            },
      stockAsOf: stockAsOf,
    );
  }

  final String name;
  final String address;
  final String? hours;
  final DateTime? hoursConfirmedAt;
  final RecordedStock stock;
  final DateTime? stockAsOf;
}
