import 'dart:typed_data';

enum ReviewStatus {
  pending('검토 대기'),
  approved('승인 완료'),
  rejected('보완 필요'),
  withdrawn('권한 철회');

  const ReviewStatus(this.label);
  final String label;
}

class AdminApplication {
  const AdminApplication({
    required this.id,
    required this.pharmacyName,
    required this.address,
    required this.status,
    required this.licenseLast4,
    required this.version,
    required this.evidenceComplete,
    required this.createdAt,
    this.businessVerifiedAt,
    this.note,
  });
  final String id, pharmacyName, address, licenseLast4;
  final ReviewStatus status;
  final int version;
  final bool evidenceComplete;
  final DateTime createdAt;
  final DateTime? businessVerifiedAt;
  final String? note;
  bool get canApprove =>
      status == ReviewStatus.pending && evidenceComplete && businessVerifiedAt != null;
  factory AdminApplication.fromMap(Map<String, dynamic> row) => AdminApplication(
    id: row['id'] as String,
    pharmacyName: row['pharmacy_name'] as String,
    address: row['address'] as String,
    status: ReviewStatus.values.byName(row['status'] as String),
    licenseLast4: row['credential_last4'] as String,
    version: (row['review_version'] as num).toInt(),
    evidenceComplete: row['evidence_complete'] == true,
    createdAt: DateTime.parse(row['created_at'] as String),
    businessVerifiedAt: DateTime.tryParse(row['business_verified_at'] as String? ?? ''),
    note: row['review_note'] as String?,
  );
}

class AdminProof {
  const AdminProof({
    required this.applicantName,
    required this.licenseNumber,
    this.email,
    this.phone,
    this.birthDate,
    this.businessNumber,
    this.licensePath,
    this.affiliationPath,
  });
  final String? applicantName,
      licensePath,
      affiliationPath,
      email,
      phone,
      birthDate,
      businessNumber;
  final String licenseNumber;
}

class AdminEvidence {
  const AdminEvidence({required this.bytes, required this.isPdf});
  final Uint8List bytes;
  final bool isPdf;
}

enum AdminDecision { approve, reject, revoke }

class AdminReviewException implements Exception {
  const AdminReviewException(this.message, {this.accessDenied = false, this.conflict = false});
  final String message;
  final bool accessDenied, conflict;
}
