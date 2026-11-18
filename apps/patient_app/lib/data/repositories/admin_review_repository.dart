import 'package:yakri_patient/domain/models/project_pharmacy_claim.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/domain/models/admin_review.dart';

abstract interface class AdminReviewRepository {
  Future<bool> allowed();
  Future<List<AdminApplication>> applications();
  Future<AdminProof> proof(String requestId);
  Future<AdminEvidence> evidence(String path);
  Future<void> review(
    AdminApplication row,
    AdminDecision decision,
    String note, {
    required bool licenseVerified,
    required bool identityVerified,
    required bool affiliationVerified,
  });
}

abstract interface class AdminReviewProvider {
  AdminReviewRepository get adminReviews;
}

abstract interface class ProjectClaimReviewRepository {
  Future<List<ProjectPharmacyClaim>> projectClaims();
  Future<void> approveProjectClaim(String id, {required bool confirmed, int version = 0});
}

abstract interface class ProjectClaimProofReader {
  Future<ProjectClaimProof> projectClaimProof(String id);
}

abstract interface class ProjectClaimDecisionRepository {
  Future<void> rejectProjectClaim(String id, {required int version, required String note});
}

class SupabaseAdminReviewRepository
    implements
        AdminReviewRepository,
        ProjectClaimReviewRepository,
        ProjectClaimProofReader,
        ProjectClaimDecisionRepository {
  const SupabaseAdminReviewRepository(this.client);
  final SupabaseClient client;

  @override
  Future<void> rejectProjectClaim(String id, {required int version, required String note}) async {
    await _rpc('admin_review_project_claim', {
      'target_claim': id,
      'expected_version': version,
      'decision': 'reject',
      'review_note': note.trim(),
      'confirm_review': false,
    });
  }

  Future<dynamic> _rpc(String name, [Map<String, dynamic> params = const {}]) async {
    try {
      return await client.rpc(name, params: params);
    } on PostgrestException catch (e) {
      if (e.code == '42501') {
        throw const AdminReviewException('관리자 권한이 없거나 변경됐어요.', accessDenied: true);
      }
      if (e.code == '40001') {
        throw const AdminReviewException('다른 검토자가 상태를 변경했어요. 목록을 새로고침해 주세요.', conflict: true);
      }
      throw const AdminReviewException('검토를 처리하지 못했어요. 확인 항목과 연결을 확인해 주세요.');
    } catch (_) {
      throw const AdminReviewException('서버에 연결하지 못했어요. 다시 시도해 주세요.');
    }
  }

  @override
  Future<ProjectClaimProof> projectClaimProof(String id) async {
    final row = await _rpc('admin_read_project_claim_proof', {'target_claim': id}) as Map;
    return ProjectClaimProof.fromMap(Map<String, dynamic>.from(row));
  }

  @override
  Future<List<ProjectPharmacyClaim>> projectClaims() async {
    final rows = await _rpc('admin_project_claims') as List;
    return [
      for (final row in rows) ProjectPharmacyClaim.fromMap(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<void> approveProjectClaim(String id, {required bool confirmed, int version = 0}) async {
    await _rpc('admin_review_project_claim', {
      'target_claim': id,
      'confirm_review': confirmed,
      'expected_version': version,
      'decision': 'approve',
      'review_note': '',
    });
  }

  @override
  Future<bool> allowed() async => await _rpc('is_review_admin') == true;
  @override
  Future<List<AdminApplication>> applications() async {
    final rows = await _rpc('list_staff_reviews') as List;
    return [
      for (final row in rows) AdminApplication.fromMap(Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<AdminProof> proof(String requestId) async {
    final data = await _rpc('read_staff_review_proof', {'target_request': requestId}) as Map;
    return AdminProof(
      applicantName: data['applicant_name'] as String?,
      email: data['account_email'] as String?,
      phone: data['contact_phone'] as String?,
      birthDate: data['birth_date'] as String?,
      businessNumber: data['business_number'] as String?,
      licenseNumber: data['license_number'] as String,
      licensePath: data['license_path'] as String?,
      affiliationPath: data['affiliation_path'] as String?,
    );
  }

  @override
  Future<AdminEvidence> evidence(String path) async {
    // Never accept arbitrary URLs. Paths come only from the audited proof RPC.
    if (!RegExp(r'^[0-9a-f-]{36}/[0-9a-f-]{36}-(license|affiliation)\.(jpg|png|pdf)$')
        .hasMatch(path)) {
      throw const AdminReviewException('증빙 경로를 확인하지 못했어요.');
    }
    if (!await allowed()) throw const AdminReviewException('관리자 권한이 변경됐어요.', accessDenied: true);
    try {
      final bytes = await client.storage.from('staff-evidence').download(path);
      if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
        throw const AdminReviewException('증빙 파일 크기를 확인해 주세요.');
      }
      final pdf = bytes.length >= 5 && String.fromCharCodes(bytes.take(5)) == '%PDF-';
      final jpg = bytes.length >= 3 && bytes[0] == 255 && bytes[1] == 216 && bytes[2] == 255;
      final png =
          bytes.length >= 8 &&
          bytes[0] == 137 &&
          bytes[1] == 80 &&
          bytes[2] == 78 &&
          bytes[3] == 71;
      if (!(pdf || jpg || png)) throw const AdminReviewException('지원하지 않는 증빙 형식이에요.');
      return AdminEvidence(bytes: bytes, isPdf: pdf);
    } on AdminReviewException {
      rethrow;
    } on StorageException catch (e) {
      final denied = e.statusCode == '403' || e.statusCode == '401';
      throw AdminReviewException(
        denied ? '증빙 열람 권한이 변경됐어요.' : '증빙을 불러오지 못했어요. 다시 시도해 주세요.',
        accessDenied: denied,
      );
    } catch (_) {
      throw const AdminReviewException('증빙을 불러오지 못했어요. 연결을 확인해 주세요.');
    }
  }

  @override
  Future<void> review(
    AdminApplication row,
    AdminDecision decision,
    String note, {
    required bool licenseVerified,
    required bool identityVerified,
    required bool affiliationVerified,
  }) async {
    await _rpc('review_staff_application', {
      'target_request': row.id,
      'expected_version': row.version,
      'decision': decision.name,
      'review_note': note.trim(),
      'license_verified': licenseVerified,
      'identity_verified': identityVerified,
      'affiliation_verified': affiliationVerified,
    });
  }
}
