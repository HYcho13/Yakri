import 'package:yakri_patient/domain/models/demo_inquiry.dart';

enum InquiryStatus {
  open,
  completed,
  cancelled,
  expired;

  static InquiryStatus fromDatabaseValue(String value) => switch (value) {
    'open' => InquiryStatus.open,
    'completed' => InquiryStatus.completed,
    'cancelled' => InquiryStatus.cancelled,
    'expired' => InquiryStatus.expired,
    _ => throw FormatException('Unknown inquiry status: $value'),
  };
}

class EphemeralLocation {
  const EphemeralLocation({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

class InquiryMedicineItem {
  const InquiryMedicineItem({
    required this.displayName,
    this.productCode,
    this.ingredientCode,
    this.dosageForm,
    this.strength,
  });

  final String displayName;
  final String? productCode;
  final String? ingredientCode;
  final String? dosageForm;
  final String? strength;

  Map<String, Object> toRpcMap() => {
    'displayName': displayName,
    'productCode': ?productCode,
    'ingredientCode': ?ingredientCode,
    'dosageForm': ?dosageForm,
    'strength': ?strength,
  };
}

class InquiryDraft {
  InquiryDraft({
    required List<InquiryMedicineItem> medicineItems,
    required this.radiusMeters,
    required this.location,
  }) : medicineItems = List.unmodifiable(medicineItems);

  final List<InquiryMedicineItem> medicineItems;
  final int radiusMeters;
  final EphemeralLocation location;
}

class InquiryRecord {
  const InquiryRecord({
    required this.id,
    required this.status,
    required this.radiusMeters,
    required this.targetCount,
    required this.createdAt,
    required this.expiresAt,
    this.closedAt,
  });

  factory InquiryRecord.fromMap(
    Map<String, dynamic> map, {
    required int targetCount,
  }) => InquiryRecord(
    id: map['id'] as String,
    status: InquiryStatus.fromDatabaseValue(map['status'] as String),
    radiusMeters: map['radius_meters'] as int,
    targetCount: targetCount,
    createdAt: DateTime.parse(map['created_at'] as String),
    expiresAt: DateTime.parse(map['expires_at'] as String),
    closedAt: switch (map['closed_at']) {
      final String value => DateTime.parse(value),
      _ => null,
    },
  );

  final String id;
  final InquiryStatus status;
  final int radiusMeters;
  final int targetCount;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? closedAt;
}

class InquiryHistoryEntry {
  InquiryHistoryEntry({
    required this.record,
    required List<InquiryMedicineItem> medicineItems,
    this.pharmacyName,
    this.demoInquiry,
  }) : medicineItems = List.unmodifiable(medicineItems);

  final DemoInquiry? demoInquiry;
  final String? pharmacyName;
  final InquiryRecord record;
  final List<InquiryMedicineItem> medicineItems;
}
