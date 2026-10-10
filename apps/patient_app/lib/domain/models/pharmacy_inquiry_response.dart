enum PharmacyInquiryResponseStatus {
  allAvailable,
  partial,
  consultationPossible,
  unavailable,
  checking;

  static PharmacyInquiryResponseStatus fromDatabaseValue(String value) => switch (value) {
    'all_available' => PharmacyInquiryResponseStatus.allAvailable,
    'partial' => PharmacyInquiryResponseStatus.partial,
    'consultation_possible' => PharmacyInquiryResponseStatus.consultationPossible,
    'unavailable' => PharmacyInquiryResponseStatus.unavailable,
    'checking' => PharmacyInquiryResponseStatus.checking,
    _ => throw FormatException('Unknown pharmacy response status: $value'),
  };
}

enum InquiryItemResponseStatus {
  available,
  consultationPossible,
  unavailable,
  checking;

  static InquiryItemResponseStatus fromDatabaseValue(String value) => switch (value) {
    'available' => InquiryItemResponseStatus.available,
    'consultation_possible' => InquiryItemResponseStatus.consultationPossible,
    'unavailable' => InquiryItemResponseStatus.unavailable,
    'checking' => InquiryItemResponseStatus.checking,
    _ => throw FormatException('Unknown item response status: $value'),
  };
}

class InquiryPharmacy {
  const InquiryPharmacy({
    required this.id,
    required this.displayName,
    required this.address,
    required this.distanceMeters,
    this.phoneNumber,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String displayName;
  final String address;
  final String? phoneNumber;
  final int distanceMeters;
  final double? latitude;
  final double? longitude;

  bool get hasMapLocation =>
      latitude != null &&
      longitude != null &&
      latitude!.isFinite &&
      longitude!.isFinite &&
      latitude! >= -90 &&
      latitude! <= 90 &&
      longitude! >= -180 &&
      longitude! <= 180;
}

class PharmacyInquiryResponseItem {
  const PharmacyInquiryResponseItem({
    required this.inquiryItemId,
    required this.status,
    this.consultationCandidateProductCode,
    this.consultationCandidateDisplayName,
  });

  factory PharmacyInquiryResponseItem.fromMap(Map<String, dynamic> map) =>
      PharmacyInquiryResponseItem(
        inquiryItemId: map['inquiry_item_id'] as int,
        status: InquiryItemResponseStatus.fromDatabaseValue(
          map['status'] as String,
        ),
        consultationCandidateProductCode: map['consultation_candidate_product_code'] as String?,
        consultationCandidateDisplayName: map['consultation_candidate_display_name'] as String?,
      );

  final int inquiryItemId;
  final InquiryItemResponseStatus status;
  final String? consultationCandidateProductCode;
  final String? consultationCandidateDisplayName;
}

class PharmacyInquiryResponse {
  PharmacyInquiryResponse({
    required this.id,
    required this.inquiryId,
    required this.pharmacy,
    required this.status,
    required this.respondedAt,
    required this.expiresAt,
    required List<PharmacyInquiryResponseItem> items,
  }) : items = List.unmodifiable(items);

  static const sourceLabel = '약국 직접 응답';

  final String id;
  final String inquiryId;
  final InquiryPharmacy pharmacy;
  final PharmacyInquiryResponseStatus status;
  final DateTime respondedAt;
  final DateTime expiresAt;
  final List<PharmacyInquiryResponseItem> items;

  bool isExpiredAt(DateTime time) => !expiresAt.isAfter(time);
}
