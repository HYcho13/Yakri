import 'package:yakri_patient/data/services/demo_inquiry_history_loader.dart';
import 'package:yakri_patient/data/repositories/project_pharmacy_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_inquiry_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';

abstract interface class DemoInquiryRepository {
  Future<DemoInquiry> sendDemo(InquiryDraft draft, String pharmacyId);
  Future<DemoInquiry> fetchDemo(String id);
  Future<DemoInquiry> cancelDemo(String id);
}

/// Uses isolated demo storage; never bypasses real pharmacy membership checks.
class SupabaseDemoInquiryRepository extends SupabaseInquiryRepository
    implements DemoInquiryRepository, ProjectPharmacyRepository {
  SupabaseDemoInquiryRepository(this.client)
    : super(
        SupabaseInquiryRemoteDataSource(client),
        historyLoader: DemoInquiryHistoryLoader(
          currentUserId: () => client.auth.currentUser?.id,
          readRows: (owner) async => await client
              .from('demo_inquiries')
              .select(
                'id, patient_id, pharmacy_name, medicine_items, status, radius_meters, created_at, expires_at, responded_at',
              )
              .eq('patient_id', owner)
              .order('created_at', ascending: false)
              .limit(50),
        ).load,
      );
  final SupabaseClient client;
  @override
  Future<List<ProjectPharmacy>> listProjectPharmacies() async {
    try {
      final rows = await client.rpc<Object?>('list_project_pharmacies') as List;
      return [
        for (final row in rows)
          ProjectPharmacy(id: row['pharmacy_id'] as String, name: row['display_name'] as String),
      ];
    } catch (_) {
      throw const InquiryRepositoryException('연결된 약국을 확인하지 못했어요.');
    }
  }

  @override
  Future<DemoInquiry> sendProject(List<InquiryMedicineItem> items, String pharmacyId) async {
    try {
      final row = await client.rpc<Object?>(
        'create_project_inquiry',
        params: {
          'selected_pharmacy_id': pharmacyId,
          'medicine_items': [for (final item in items) item.toRpcMap()],
        },
      );
      return DemoInquiry.fromMap(Map<String, dynamic>.from(row as Map));
    } on PostgrestException catch (error) {
      if (error.message == 'pharmacy_intake_paused') {
        throw const InquiryRepositoryException('이 약국은 문의 접수가 중지되어 있어요.');
      }
      throw const InquiryRepositoryException('문의를 보내지 못했어요. 약품·계정 연결·필수 동의를 확인해 주세요.');
    } catch (_) {
      throw const InquiryRepositoryException('문의를 보내지 못했어요. 다시 시도해 주세요.');
    }
  }

  Map<String, Object> _location(EphemeralLocation location, int radius) => {
    'requested_latitude': location.latitude,
    'requested_longitude': location.longitude,
    'requested_radius_meters': radius,
  };
  @override
  Future<int> countNearbyParticipatingPharmacies({
    required EphemeralLocation location,
    required int radiusMeters,
  }) async {
    try {
      return (await client.rpc<Object?>(
        'count_demo_pharmacies',
        params: _location(location, radiusMeters),
      ) as num).toInt();
    } catch (_) {
      throw const InquiryRepositoryException('주변 약국 수를 확인하지 못했어요. 다시 시도해 주세요.');
    }
  }

  @override
  Future<List<InquiryPharmacy>> fetchNearbyDirectory({
    required EphemeralLocation location,
    required int radiusMeters,
  }) async {
    try {
      final rows = await client.rpc<Object?>(
        'list_demo_pharmacies',
        params: _location(location, radiusMeters),
      ) as List;
      return [
        for (final row in rows)
          InquiryPharmacy(
            id: row['pharmacy_id'] as String,
            displayName: row['display_name'] as String,
            address: row['address'] as String,
            phoneNumber: row['phone_number'] as String?,
            distanceMeters: (row['distance_meters'] as num).toInt(),
            latitude: (row['latitude'] as num).toDouble(),
            longitude: (row['longitude'] as num).toDouble(),
          ),
      ];
    } catch (_) {
      throw const InquiryRepositoryException('주변 약국 위치를 불러오지 못했어요. 다시 시도해 주세요.');
    }
  }

  @override
  Future<InquiryRecord> createInquiry(InquiryDraft draft) async =>
      throw const InquiryRepositoryException('약국 한 곳을 먼저 선택해 주세요.');
  @override
  Future<DemoInquiry> sendDemo(InquiryDraft draft, String pharmacyId) async {
    try {
      final row = await client.rpc<Object?>(
        'create_demo_inquiry',
        params: {
          ..._location(draft.location, draft.radiusMeters),
          'selected_pharmacy_id': pharmacyId,
          'medicine_items': [for (final item in draft.medicineItems) item.toRpcMap()],
        },
      );
      return DemoInquiry.fromMap(Map<String, dynamic>.from(row as Map));
    } on PostgrestException catch (error) {
      if (error.message == 'pharmacy_intake_paused') {
        throw const InquiryRepositoryException('이 약국은 현재 앱 문의 접수가 중지되어 있어요. 다른 약국을 선택해 주세요.');
      }
      if (error.message.contains('unverified_medicine')) {
        throw const InquiryRepositoryException('기준정보에서 확인한 약품만 문의할 수 있어요. 약품을 다시 선택해 주세요.');
      }
      throw const InquiryRepositoryException('문의를 보내지 못했어요. 로그인·필수 동의와 약국 위치를 확인해 주세요.');
    } catch (_) {
      throw const InquiryRepositoryException('문의를 보내지 못했어요. 로그인·필수 동의와 약국 위치를 확인해 주세요.');
    }
  }

  @override
  Future<DemoInquiry> fetchDemo(String id) async {
    try {
      return DemoInquiry.fromMap(
        await client.from('demo_inquiries').select().eq('id', id).single(),
      );
    } catch (_) {
      throw const InquiryRepositoryException('문의 상태를 불러오지 못했어요.');
    }
  }

  @override
  Future<DemoInquiry> cancelDemo(String id) async {
    try {
      final row = await client.rpc<Object?>(
        'cancel_demo_inquiry',
        params: {'target_inquiry_id': id},
      );
      return DemoInquiry.fromMap(Map<String, dynamic>.from(row as Map));
    } catch (_) {
      throw const InquiryRepositoryException('이미 수신했거나 만료된 문의는 취소할 수 없어요. 상태를 다시 확인해 주세요.');
    }
  }
}
