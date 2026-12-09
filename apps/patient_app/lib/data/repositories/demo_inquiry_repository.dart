import 'package:yakri_patient/data/repositories/inquiry_stock_advisory_repository.dart';
import 'package:yakri_patient/data/services/pending_demo_requests.dart';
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

abstract interface class PatientReplySubscriptionRepository {
  Future<bool> hasReplySubscription(String inquiryId);
  Future<void> setReplySubscription(
    String inquiryId, {
    String? fid,
    String? activityToken,
  });
}

abstract interface class DurableDemoReceipt {
  Future<void> acknowledgeDemoReceipt(String inquiryId);
}

/// Uses isolated demo storage; never bypasses real pharmacy membership checks.
class SupabaseDemoInquiryRepository extends SupabaseInquiryRepository
    implements
        DemoInquiryRepository,
        ProjectPharmacyRepository,
        DurableDemoReceipt,
        InquiryStockAdvisoryRepository,
        PatientReplySubscriptionRepository {
  SupabaseDemoInquiryRepository(this.client)
    : super(
        SupabaseInquiryRemoteDataSource(client),
        historyLoader: DemoInquiryHistoryLoader(
          currentUserId: () => client.auth.currentUser?.id,
          readRows: (owner) async => await client
              .from('demo_inquiries')
              .select(
                'id, patient_id, pharmacy_name, medicine_items, status, radius_meters, created_at, expires_at, responded_at, received_at, response_items, response_expires_at, response_origin',
              )
              .eq('patient_id', owner)
              .order('created_at', ascending: false)
              .limit(50),
        ).load,
      );
  final SupabaseClient client;
  final PendingDemoRequests _pendingRequests = PendingDemoRequests();
  @override
  Future<void> acknowledgeDemoReceipt(String inquiryId) async {
    final owner = client.auth.currentUser?.id;
    if (owner != null) await _pendingRequests.acknowledge(owner, inquiryId);
  }

  @override
  Future<List<ProjectPharmacy>> listProjectPharmacies() async {
    try {
      final rows = await client.rpc<Object?>('list_project_pharmacies') as List;
      return [
        for (final row in rows)
          ProjectPharmacy(
            id: row['pharmacy_id'] as String,
            name: row['display_name'] as String,
          ),
      ];
    } catch (_) {
      throw const InquiryRepositoryException('연결된 약국을 확인하지 못했어요.');
    }
  }

  @override
  Future<DemoInquiry> sendProject(
    List<InquiryMedicineItem> items,
    String pharmacyId,
  ) async {
    try {
      return await _sendDurable('create_project_inquiry_v2', {
        'selected_pharmacy_id': pharmacyId,
        'medicine_items': [for (final item in items) item.toRpcMap()],
      });
    } on PendingRequestLimitException {
      throw const InquiryRepositoryException(
        '미확인 요청이 많아요. 문의 기록을 확인한 뒤 설정에서 재시도 정보를 관리해 주세요.',
      );
    } on PostgrestException catch (error) {
      if (error.message == 'pharmacy_intake_paused') {
        throw const InquiryRepositoryException('이 약국은 문의 접수가 중지되어 있어요.');
      }
      throw const InquiryRepositoryException(
        '문의를 보내지 못했어요. 약품·계정 연결·필수 동의를 확인해 주세요.',
      );
    } catch (_) {
      throw const InquiryRepositoryException(
        '문의 접수 여부를 확인하지 못했어요. 문의 기록을 확인하거나 다시 시도해 주세요.',
      );
    }
  }

  Future<DemoInquiry> _sendDurable(
    String rpc,
    Map<String, Object> params,
  ) async {
    final owner = client.auth.currentUser?.id;
    if (owner == null) throw StateError('Authentication required');
    final requestId = await _pendingRequests.requestId(owner, params);
    final row = await client.rpc<Object?>(
      rpc,
      params: {
        ...params,
        'request_id': requestId.id,
        'request_token': requestId.token,
        'expected_owner': owner,
      },
    );
    if (client.auth.currentUser?.id != owner)
      throw StateError('Account changed while submitting');
    final result = DemoInquiry.fromMap(Map<String, dynamic>.from(row as Map));
    await _pendingRequests.attachResult(owner, requestId.id, result.id);
    return result;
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
      throw const InquiryRepositoryException(
        '주변 약국 위치를 불러오지 못했어요. 다시 시도해 주세요.',
      );
    }
  }

  @override
  Future<InquiryRecord> createInquiry(InquiryDraft draft) async =>
      throw const InquiryRepositoryException('약국 한 곳을 먼저 선택해 주세요.');
  @override
  Future<DemoInquiry> sendDemo(InquiryDraft draft, String pharmacyId) async {
    try {
      return await _sendDurable('create_demo_inquiry_v2', {
        ..._location(draft.location, draft.radiusMeters),
        'selected_pharmacy_id': pharmacyId,
        'medicine_items': [
          for (final item in draft.medicineItems) item.toRpcMap(),
        ],
      });
    } on PendingRequestLimitException {
      throw const InquiryRepositoryException(
        '미확인 요청이 많아요. 문의 기록을 확인한 뒤 설정에서 재시도 정보를 관리해 주세요.',
      );
    } on PostgrestException catch (error) {
      if (error.message == 'pharmacy_intake_paused') {
        throw const InquiryRepositoryException(
          '이 약국은 현재 앱 문의 접수가 중지되어 있어요. 다른 약국을 선택해 주세요.',
        );
      }
      if (error.message.contains('unverified_medicine')) {
        throw const InquiryRepositoryException(
          '기준정보에서 확인한 약품만 문의할 수 있어요. 약품을 다시 선택해 주세요.',
        );
      }
      throw const InquiryRepositoryException(
        '문의 접수 여부를 확인하지 못했어요. 다시 보내기 전에 문의 기록을 확인해 주세요.',
      );
    } catch (_) {
      throw const InquiryRepositoryException(
        '문의 접수 여부를 확인하지 못했어요. 다시 보내기 전에 문의 기록을 확인해 주세요.',
      );
    }
  }

  @override
  Future<bool> hasReplySubscription(String inquiryId) => client.rpc<bool>(
    'patient_reply_subscription_status',
    params: {'target_inquiry_id': inquiryId},
  );

  @override
  Future<void> setReplySubscription(
    String inquiryId, {
    String? fid,
    String? activityToken,
  }) async {
    await client.rpc<bool>(
      'set_patient_reply_subscription',
      params: {
        'target_inquiry_id': inquiryId,
        'fcm_fid': fid,
        'activity_token': activityToken,
      },
    );
  }

  @override
  Future<InquiryStockAdvisory?> fetchStockAdvisory(String inquiryId) async {
    final owner = client.auth.currentUser?.id;
    if (owner == null) return null;
    final row = await client.rpc<Object?>(
      'inquiry_public_stock_advisory',
      params: {'target_inquiry_id': inquiryId},
    );
    if (row is! Map || client.auth.currentUser?.id != owner) return null;
    return InquiryStockAdvisory.fromJson(Map<String, dynamic>.from(row));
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
      throw const InquiryRepositoryException(
        '이미 수신했거나 만료된 문의는 취소할 수 없어요. 상태를 다시 확인해 주세요.',
      );
    }
  }
}
