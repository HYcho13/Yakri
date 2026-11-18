import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/domain/models/admin_operations.dart';

abstract interface class OperationsRepository {
  Future<AdminDashboard> dashboard();
  Future<List<OperationItem>> list(AdminModule kind, {String search = ''});
  Future<Map<String, dynamic>> detail(AdminModule kind, String id);
  Future<void> cancelInquiry(String id, String reason);
  Future<void> setPharmacy(OperationItem item, bool pauseIntake, bool pauseResponse, String reason);
  Future<void> replySupport(OperationItem item, String reply, String status);
  Future<List<OperationItem>> ownSupport();
  Future<void> createSupport(String category, String subject, String body, bool consent);
}

abstract interface class RegionalOperationsRepository {
  Future<List<AdminOperationRegion>> regions();
  Future<AdminOperationPage> regionalList(
    AdminModule kind, {
    String province = '',
    String district = '',
    String pharmacyId = '',
    String status = '',
    String search = '',
    int offset = 0,
  });
}

abstract interface class OperationsProvider {
  OperationsRepository get operations;
}

class SupabaseOperationsRepository implements OperationsRepository, RegionalOperationsRepository {
  const SupabaseOperationsRepository(this.client);
  final SupabaseClient client;
  Future<dynamic> _rpc(String name, [Map<String, dynamic> params = const {}]) async {
    try {
      return await client.rpc(name, params: params);
    } on PostgrestException catch (e) {
      throw OperationsException(
        e.code == '42501'
            ? '계정 권한을 다시 확인해 주세요.'
            : e.code == '40001'
            ? '상태가 변경됐어요. 새로고침 후 다시 처리해 주세요.'
            : e.message == 'support_rate_limit'
            ? '문의는 한 시간에 최대 5건 접수할 수 있어요.'
            : '요청을 처리하지 못했어요. 입력 내용과 연결을 확인해 주세요.',
        denied: e.code == '42501',
        conflict: e.code == '40001',
      );
    } catch (_) {
      throw const OperationsException('서버에 연결하지 못했어요. 다시 시도해 주세요.');
    }
  }

  @override
  Future<List<AdminOperationRegion>> regions() async => [
    for (final row in await _rpc('admin_operation_regions') as List)
      AdminOperationRegion.fromMap(Map<String, dynamic>.from(row as Map)),
  ];
  @override
  Future<AdminOperationPage> regionalList(
    AdminModule kind, {
    String province = '',
    String district = '',
    String pharmacyId = '',
    String status = '',
    String search = '',
    int offset = 0,
  }) async {
    final data = Map<String, dynamic>.from(
      await _rpc('admin_regional_operations', {
        'module_kind': kind.name,
        'province_filter': province,
        'district_filter': district,
        'pharmacy_filter': pharmacyId.isEmpty ? null : pharmacyId,
        'status_filter': status,
        'search_text': search.trim(),
        'page_offset': offset,
      }) as Map,
    );
    return AdminOperationPage(
      rows: [
        for (final row in data['rows'] as List)
          OperationItem.fromMap(kind, Map<String, dynamic>.from(row as Map)),
      ],
      total: (data['total'] as num).toInt(),
      offset: (data['offset'] as num).toInt(),
      limit: (data['limit'] as num).toInt(),
    );
  }

  @override
  Future<AdminDashboard> dashboard() async =>
      AdminDashboard.fromMap(Map<String, dynamic>.from(await _rpc('admin_dashboard') as Map));
  @override
  Future<List<OperationItem>> list(AdminModule kind, {String search = ''}) async {
    final name = switch (kind) {
      AdminModule.inquiries => 'admin_inquiry_list',
      AdminModule.pharmacies => 'admin_pharmacy_list',
      AdminModule.support => 'admin_support_list',
      AdminModule.history => 'admin_operation_events',
    };
    final rows = await _rpc(
      name,
      kind == AdminModule.pharmacies ? {'search_text': search.trim()} : const {},
    ) as List;
    return [
      for (final row in rows) OperationItem.fromMap(kind, Map<String, dynamic>.from(row as Map)),
    ];
  }

  @override
  Future<Map<String, dynamic>> detail(AdminModule kind, String id) async =>
      Map<String, dynamic>.from(
        await _rpc(
          kind == AdminModule.inquiries ? 'admin_inquiry_detail' : 'admin_support_detail',
          {kind == AdminModule.inquiries ? 'target_inquiry' : 'target_ticket': id},
        ) as Map,
      );
  @override
  Future<void> cancelInquiry(String id, String reason) async {
    await _rpc('admin_cancel_inquiry', {'target_inquiry': id, 'reason': reason.trim()});
  }

  @override
  Future<void> setPharmacy(
    OperationItem item,
    bool pauseIntake,
    bool pauseResponse,
    String reason,
  ) async {
    await _rpc('admin_set_pharmacy_operation', {
      'target_pharmacy': item.id,
      'expected_version': item.version,
      'pause_intake': pauseIntake,
      'pause_response': pauseResponse,
      'reason': reason.trim(),
    });
  }

  @override
  Future<void> replySupport(OperationItem item, String reply, String status) async {
    await _rpc('admin_reply_support', {
      'target_ticket': item.id,
      'expected_version': item.version,
      'reply_body': reply.trim(),
      'next_status': status,
    });
  }

  @override
  Future<List<OperationItem>> ownSupport() async => [
    for (final row in await _rpc('list_own_support_tickets') as List)
      OperationItem.fromMap(AdminModule.support, Map<String, dynamic>.from(row as Map)),
  ];
  @override
  Future<void> createSupport(String category, String subject, String body, bool consent) async {
    await _rpc('create_support_ticket', {
      'category': category,
      'subject': subject.trim(),
      'body': body.trim(),
      'consent': consent,
    });
  }
}
