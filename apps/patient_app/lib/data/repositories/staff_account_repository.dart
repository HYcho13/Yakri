import 'package:yakri_patient/data/services/staff_push/staff_push_manager.dart';
import 'package:yakri_patient/data/services/staff_push/staff_push_registry.dart';
import 'package:yakri_patient/data/repositories/pharmacy_inventory_repository.dart';
import 'package:yakri_patient/data/repositories/operations_repository.dart';
import 'package:yakri_patient/data/repositories/admin_review_repository.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';

class StaffWorkspaceAccessException extends InquiryRepositoryException {
  const StaffWorkspaceAccessException(super.message);
}

class StaffAccountContext {
  const StaffAccountContext({
    required this.canRespond,
    this.registration,
    this.businessVerification,
    this.canAdmin = false,
    this.accountRole = 'user',
    this.pharmacyNames = const [],
  });
  final bool canRespond;
  final bool canAdmin;
  final String accountRole;
  final List<String> pharmacyNames;
  String get roleLabel => switch (accountRole) {
    'admin' => '운영자 / 관리자',
    'pharmacist' => '약사 · 승인 완료',
    'project_operator' => '프로젝트 운영 담당자',
    'pharmacist_applicant' => '약사 확인 신청자',
    _ => '일반 사용자',
  };
  final Map<String, dynamic>? registration;
  final Map<String, dynamic>? businessVerification;
}

class StaffPharmacy {
  const StaffPharmacy({required this.id, required this.name, required this.pendingCount});
  final String id;
  final String name;
  final int pendingCount;
}

class StaffInquiry {
  const StaffInquiry({
    required this.record,
    required this.medicineNames,
    this.medicineCodes = const [],
    this.responseOrigin,
  });
  final String? responseOrigin;
  final DemoInquiry record;
  final List<String> medicineNames;
  final List<String?> medicineCodes;
}

abstract interface class StaffAccountRepository {
  Future<void> saveStaffIntent(String email, bool staff);
  Future<bool> staffIntent(String email);
  Future<StaffAccountContext> accountContext();
  Future<void> submitRegistration({
    required String pharmacyName,
    required String address,
    required String credentialKind,
    required String credentialNumber,
    required bool consent,
    String? applicantName,
    String? contactPhone,
    String? birthDate,
    bool birthConsent = false,
    String? licenseObject,
    String? affiliationObject,
  });
  Future<List<StaffPharmacy>> pharmacies();
  Future<List<StaffInquiry>> inquiries(String pharmacyId);
  Future<void> receive(String inquiryId);
  Future<void> respond(String inquiryId, List<String> statuses);
}

abstract interface class StaffAdminLink {
  Future<void> openAdminWeb();
}

abstract interface class StaffEvidenceUploader {
  Future<String?> pickAndUploadEvidence(String kind);
}

abstract interface class StaffBusinessVerifier {
  Future<DateTime> verifyBusiness({
    required String email,
    required String pharmacyName,
    required String address,
    required String businessNumber,
    required String representativeName,
    required String openedOn,
    required bool consent,
  });
}

abstract interface class StaffPushProvider {
  StaffPushManager createStaffPushManager();
}

abstract interface class StaffAccountProvider {
  StaffAccountRepository get staffAccounts;
}

class SupabaseStaffAccountRepository
    implements
        StaffAccountRepository,
        StaffBusinessVerifier,
        StaffEvidenceUploader,
        StaffAdminLink,
        AdminReviewProvider,
        OperationsProvider,
        PharmacyInventoryProvider,
        StaffPushProvider {
  const SupabaseStaffAccountRepository(this.client);
  final SupabaseClient client;
  @override
  StaffPushManager createStaffPushManager() => staffPushManagerFor(client);
  @override
  PharmacyInventoryRepository get inventory => SupabasePharmacyInventoryRepository(client);
  @override
  AdminReviewRepository get adminReviews => SupabaseAdminReviewRepository(client);
  @override
  OperationsRepository get operations => SupabaseOperationsRepository(client);
  String _intentKey(String email) => 'yakri_staff_intent:${email.trim().toLowerCase()}';
  @override
  Future<DateTime> verifyBusiness({
    required String email,
    required String pharmacyName,
    required String address,
    required String businessNumber,
    required String representativeName,
    required String openedOn,
    required bool consent,
  }) async {
    try {
      final result = await client.functions.invoke(
        'verify-staff-business',
        body: {
          'email': email.trim(),
          'pharmacy_name': pharmacyName.trim(),
          'address': address.trim(),
          'business_number': businessNumber.trim(),
          'representative_name': representativeName.trim(),
          'opened_on': openedOn.trim(),
          'accepted_collection_consent': consent,
        },
      );
      final data = result.data;
      if (data is! Map || data['verified'] != true || data['expires_at'] is! String) {
        throw const InquiryRepositoryException('사업자 정보를 확인하지 못했어요.');
      }
      return DateTime.parse(data['expires_at'] as String);
    } on FunctionException catch (error) {
      final details = error.details;
      final code = details is Map ? details['code'] : null;
      throw InquiryRepositoryException(switch (code) {
        'not_configured' => '공식 사업자 확인 서비스가 아직 연결되지 않았어요. 확인 전에는 약국 가입을 진행할 수 없습니다.',
        'pharmacy_not_found' => '공개 약국 목록과 약국명·주소가 일치하지 않아요. 등록증과 공개 등록 정보를 확인해 주세요.',
        'business_mismatch' => '국세청 정보와 일치하지 않아요. 사업자번호·대표자명·개업일자·상호·주소를 확인해 주세요.',
        'business_not_active' => '계속 사업 상태로 확인되지 않았어요. 휴업·폐업 상태를 확인해 주세요.',
        'rate_limited' => '조회 횟수 제한에 도달했어요. 잠시 후 다시 확인해 주세요.',
        'invalid_input' => '이메일과 사업자 정보·조회 동의를 확인해 주세요.',
        _ => '공식 사업자 조회에 연결하지 못했어요. 확인 전에는 가입을 진행할 수 없습니다.',
      });
    } on InquiryRepositoryException {
      rethrow;
    } catch (_) {
      throw const InquiryRepositoryException('공식 사업자 조회에 연결하지 못했어요. 다시 시도해 주세요.');
    }
  }

  @override
  Future<void> openAdminWeb() async {
    if (await _rpc('is_review_admin') != true) {
      throw const InquiryRepositoryException('운영자 권한을 다시 확인해 주세요.');
    }
    if (!await launchUrl(
      Uri.parse('https://yakri-demo.pages.dev/#/admin'),
      mode: LaunchMode.externalApplication,
    )) {
      throw const InquiryRepositoryException('관리자 웹을 열지 못했어요. 다시 시도해 주세요.');
    }
  }

  @override
  Future<String?> pickAndUploadEvidence(String kind) async {
    final user = client.auth.currentUser;
    if (user == null || !['license', 'affiliation'].contains(kind)) {
      throw const InquiryRepositoryException('로그인 후 증빙을 첨부해 주세요.');
    }
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    final png =
        bytes.length > 8 && bytes[0] == 137 && bytes[1] == 80 && bytes[2] == 78 && bytes[3] == 71;
    final jpg = bytes.length > 3 && bytes[0] == 255 && bytes[1] == 216 && bytes[2] == 255;
    if ((!png && !jpg) || bytes.length > 5 * 1024 * 1024) {
      throw const InquiryRepositoryException('5MB 이하 JPG 또는 PNG 사진을 선택해 주세요.');
    }
    final path = '${user.id}/${const Uuid().v4()}-$kind.${png ? 'png' : 'jpg'}';
    try {
      await client.storage
          .from('staff-evidence')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: png ? 'image/png' : 'image/jpeg', upsert: false),
          );
      return path;
    } catch (_) {
      throw const InquiryRepositoryException('증빙 사진을 첨부하지 못했어요. 연결과 파일 형식을 확인해 주세요.');
    }
  }

  @override
  Future<void> saveStaffIntent(String email, bool staff) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_intentKey(email), staff);
  }

  @override
  Future<bool> staffIntent(String email) async =>
      (await SharedPreferences.getInstance()).getBool(_intentKey(email)) ?? false;
  Future<Object?> _rpc(String name, [Map<String, Object?> params = const {}]) async {
    try {
      return await client.rpc<Object?>(name, params: params);
    } on PostgrestException catch (error) {
      if ({
        'operator_approval_required',
        'pharmacy_access_required',
        'active_profile_required',
        'active_session_required',
        'authentication_required',
      }.contains(error.message)) {
        throw const StaffWorkspaceAccessException('담당자 업무 권한이 변경됐어요. 승인 상태를 다시 확인해 주세요.');
      }
      throw InquiryRepositoryException(switch (error.message) {
        'pharmacy_response_paused' => '운영상 이 약국의 응답이 제한되어 있어요. 관리자에게 문의해 주세요.',
        'business_verification_required' => '사업자 확인이 없거나 유효시간이 지났어요. 공식 조회 후 다시 신청해 주세요.',
        'confirmed_email_required' => '이메일 인증을 완료한 계정으로 신청해 주세요.',
        'business_number_mismatch' => '조회한 사업자등록번호와 제출한 번호가 달라요. 다시 확인해 주세요.',
        _ => '요청을 처리하지 못했어요. 승인 상태와 연결을 확인해 주세요.',
      });
    } catch (_) {
      throw const InquiryRepositoryException('요청을 처리하지 못했어요. 계정 승인·문의 상태와 연결을 확인해 주세요.');
    }
  }

  @override
  Future<StaffAccountContext> accountContext() async {
    final row = await _rpc('get_staff_account_context') as Map;
    return StaffAccountContext(
      canRespond: row['can_respond'] == true,
      canAdmin: row['can_admin'] == true,
      accountRole: row['account_role'] is String ? row['account_role'] as String : 'user',
      pharmacyNames: [
        for (final value in (row['pharmacy_names'] as List? ?? []))
          if (value is String) value,
      ],
      businessVerification: row['business_verification'] == null
          ? null
          : Map<String, dynamic>.from(row['business_verification'] as Map),
      registration: row['registration'] == null
          ? null
          : Map<String, dynamic>.from(row['registration'] as Map),
    );
  }

  @override
  Future<void> submitRegistration({
    required String pharmacyName,
    required String address,
    required String credentialKind,
    required String credentialNumber,
    required bool consent,
    String? applicantName,
    String? contactPhone,
    String? birthDate,
    bool birthConsent = false,
    String? licenseObject,
    String? affiliationObject,
  }) async {
    if (credentialKind != 'pharmacist_license' ||
        applicantName == null ||
        licenseObject == null ||
        affiliationObject == null) {
      throw const InquiryRepositoryException('이름·약사면허 번호·면허 증빙·약국 소속 자료를 첨부해 주세요.');
    }
    if (contactPhone == null || !RegExp(r'^0[0-9]{8,10}$').hasMatch(contactPhone)) {
      throw const InquiryRepositoryException('연락처를 확인해 주세요.');
    }
    if (birthDate != null && !birthConsent) {
      throw const InquiryRepositoryException('생년월일 제공 동의를 확인해 주세요.');
    }
    await _rpc('submit_pharmacist_application_v2', {
      'pharmacy_name': pharmacyName.trim(),
      'pharmacy_address': address.trim(),
      'applicant_name': applicantName.trim(),
      'contact_phone': contactPhone,
      'birth_date': birthDate,
      'accepted_birth_consent': birthConsent,
      'license_number': credentialNumber.trim(),
      'license_object': licenseObject,
      'affiliation_object': affiliationObject,
      'accepted_collection_consent': consent,
    });
  }

  @override
  Future<List<StaffPharmacy>> pharmacies() async {
    final rows = await _rpc('list_demo_operator_pharmacies') as List;
    return [
      for (final row in rows)
        StaffPharmacy(
          id: row['pharmacy_id'] as String,
          name: row['display_name'] as String,
          pendingCount: (row['pending_count'] as num).toInt(),
        ),
    ];
  }

  @override
  Future<List<StaffInquiry>> inquiries(String pharmacyId) async {
    final rows =
        await _rpc('list_demo_operator_inquiries', {'selected_pharmacy_id': pharmacyId}) as List;
    return [
      for (final row in rows)
        StaffInquiry(
          record: DemoInquiry.fromMap(Map<String, dynamic>.from(row as Map)),
          responseOrigin: row['response_origin'] as String?,
          medicineCodes: [
            for (final item in row['medicine_items'] as List)
              if (item['productCode'] case final String code) code else null,
          ],
          medicineNames: [
            for (final item in row['medicine_items'] as List) item['displayName'] as String,
          ],
        ),
    ];
  }

  @override
  Future<void> receive(String inquiryId) async {
    await _rpc('receive_demo_operator_inquiry', {'target_inquiry_id': inquiryId});
  }

  @override
  Future<void> respond(String inquiryId, List<String> statuses) async {
    await _rpc('respond_demo_inquiry', {
      'target_inquiry_id': inquiryId,
      'response_items': [
        for (var i = 0; i < statuses.length; i++) {'item_position': i, 'status': statuses[i]},
      ],
    });
  }
}
