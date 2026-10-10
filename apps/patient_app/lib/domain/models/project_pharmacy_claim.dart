class ProjectPharmacyClaim {
  const ProjectPharmacyClaim({
    required this.id,
    required this.name,
    required this.address,
    required this.approved,
    this.note,
    this.proofComplete = true,
    this.version = 0,
    this.status = 'pending',
    this.reviewNote,
  });
  factory ProjectPharmacyClaim.fromMap(Map<String, dynamic> row) => ProjectPharmacyClaim(
    id: row['id'] as String,
    name: row['pharmacy_name'] as String,
    address: row['address'] as String? ?? '',
    note: row['note'] as String?,
    approved: row['pharmacy_id'] != null,
    proofComplete: row['proof_complete'] == true,
    version: (row['review_version'] as num?)?.toInt() ?? 0,
    status: row['claim_status'] as String? ?? 'pending',
    reviewNote: row['review_note'] as String?,
  );
  final String id, name, address;
  final String? note;
  final bool approved, proofComplete;
  final int version;
  final String status;
  final String? reviewNote;
}

class ProjectClaimProof {
  const ProjectClaimProof({
    required this.applicantName,
    required this.email,
    required this.phone,
    required this.businessNumber,
    required this.licenseNumber,
    required this.licensePath,
    required this.affiliationPath,
    this.birthDate,
  });
  factory ProjectClaimProof.fromMap(Map<String, dynamic> row) => ProjectClaimProof(
    applicantName: row['applicant_name'] as String,
    email: row['account_email'] as String,
    phone: row['contact_phone'] as String,
    businessNumber: row['business_number'] as String,
    licenseNumber: row['license_number'] as String,
    birthDate: row['birth_date'] as String?,
    licensePath: row['license_path'] as String,
    affiliationPath: row['affiliation_path'] as String,
  );
  final String applicantName,
      email,
      phone,
      businessNumber,
      licenseNumber,
      licensePath,
      affiliationPath;
  final String? birthDate;
}
