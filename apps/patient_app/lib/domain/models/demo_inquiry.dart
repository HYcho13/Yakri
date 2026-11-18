enum DemoInquiryPhase {
  waitingReceipt,
  waitingResponse,
  responseReady,
  responseStale,
  responseUnverified,
  expired,
  cancelled,
  unavailable,
}

class DemoInquiry {
  const DemoInquiry({
    required this.id,
    required this.pharmacyName,
    required this.status,
    required this.expiresAt,
    this.respondedAt,
    this.responseExpiresAt,
    this.responses = const [],
    this.createdAt,
    this.receivedAt,
    this.responseOrigin = 'staff_manual',
  });
  factory DemoInquiry.fromMap(Map<String, dynamic> row) => DemoInquiry(
    id: row['id'] as String,
    pharmacyName: row['pharmacy_name'] as String,
    status: row['status'] as String,
    responseOrigin: row['response_origin'] as String? ?? 'staff_manual',
    createdAt: DateTime.tryParse(row['created_at'] as String? ?? ''),
    receivedAt: DateTime.tryParse(row['received_at'] as String? ?? ''),
    expiresAt: DateTime.parse(row['expires_at'] as String),
    respondedAt: row['responded_at'] == null ? null : DateTime.parse(row['responded_at'] as String),
    responseExpiresAt: row['response_expires_at'] == null
        ? null
        : DateTime.parse(row['response_expires_at'] as String),
    responses: [
      for (final item in (row['response_items'] as List? ?? []))
        DemoMedicineResponse(name: item['displayName'] as String, status: item['status'] as String),
    ],
  );
  final String id;
  final String pharmacyName;
  final String status;
  final String responseOrigin;
  final DateTime expiresAt;
  final DateTime? respondedAt;
  final DateTime? responseExpiresAt;
  final List<DemoMedicineResponse> responses;
  final DateTime? createdAt;
  final DateTime? receivedAt;

  DemoInquiryPhase phaseAt(DateTime now) {
    if (status == 'cancelled') return DemoInquiryPhase.cancelled;
    if (status == 'responded') {
      if (responseExpiresAt == null) return DemoInquiryPhase.responseUnverified;
      return responseExpiresAt?.isAfter(now) == true
          ? DemoInquiryPhase.responseReady
          : DemoInquiryPhase.responseStale;
    }
    if (status != 'queued' && status != 'received') return DemoInquiryPhase.unavailable;
    if (!expiresAt.isAfter(now)) return DemoInquiryPhase.expired;
    return status == 'received'
        ? DemoInquiryPhase.waitingResponse
        : DemoInquiryPhase.waitingReceipt;
  }
}

class DemoMedicineResponse {
  const DemoMedicineResponse({required this.name, required this.status});
  final String name;
  final String status;
}

String demoResponseLabel(String status) => switch (status) {
  'available' => '원처방약 보유 응답',
  'consultation_possible' => '동일성분 후보 약사 상담 가능',
  'unavailable' => '보유하지 않음 응답',
  _ => '확인 필요',
};
