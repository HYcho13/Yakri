import 'package:file_selector/file_selector.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';
import 'package:yakri_patient/data/services/inventory_csv_parser.dart';

abstract interface class PharmacyInventoryRepository {
  Future<List<InventoryPharmacy>> pharmacies();
  Future<InventoryPage> list(String pharmacyId, {String search = '', int offset = 0});
  Future<InventoryPreview?> pickCsv(String pharmacyId);
  Future<InventoryPreview> prepareCsv(String pharmacyId, List<int> bytes);
  Future<InventoryPreview> fetchMysqlDemo(String pharmacyId);
  Future<InventoryCommitResult> commit(String batchId);
}

abstract interface class PharmacyInventoryProvider {
  PharmacyInventoryRepository get inventory;
}

class SupabasePharmacyInventoryRepository implements PharmacyInventoryRepository {
  const SupabasePharmacyInventoryRepository(this.client);
  final SupabaseClient client;
  Future<dynamic> _rpc(String name, [Map<String, dynamic> args = const {}]) async {
    try {
      return await client.rpc<Object?>(name, params: args).timeout(const Duration(seconds: 15));
    } on PostgrestException catch (e) {
      throw InventoryException(
        e.code == '42501'
            ? '이 약국의 재고 관리 권한과 로그인 상태를 확인해 주세요.'
            : e.code == 'PT409' || e.code == '40001'
            ? '다른 작업에서 재고가 바뀌었어요. 파일을 다시 검증해 주세요.'
            : '재고를 처리하지 못했어요. 기준정보·파일·연결을 확인해 주세요.',
      );
    } catch (_) {
      throw const InventoryException('재고 서버에 연결하지 못했어요. 다시 시도해 주세요.');
    }
  }

  @override
  Future<List<InventoryPharmacy>> pharmacies() async => [
    for (final row in await _rpc('inventory_pharmacies') as List)
      InventoryPharmacy.fromMap(Map<String, dynamic>.from(row as Map)),
  ];
  @override
  Future<InventoryPage> list(String pharmacyId, {String search = '', int offset = 0}) async {
    final v = await _rpc('inventory_list', {
      'selected_pharmacy_id': pharmacyId,
      'search_text': search,
      'page_offset': offset,
    }) as Map;
    return InventoryPage([
      for (final row in v['rows'] as List)
        InventoryItem.fromMap(Map<String, dynamic>.from(row as Map)),
    ], (v['total'] as num).toInt());
  }

  @override
  Future<InventoryPreview?> pickCsv(String pharmacyId) async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: '재고 CSV',
          extensions: ['csv'],
          mimeTypes: ['text/csv'],
          uniformTypeIdentifiers: ['public.comma-separated-values-text'],
        ),
      ],
    );
    if (file == null) return null;
    if (await file.length() > 1024 * 1024) throw const InventoryException('CSV는1MB 이하로 선택해 주세요.');
    return prepareCsv(pharmacyId, await file.readAsBytes());
  }

  @override
  Future<InventoryPreview> prepareCsv(String pharmacyId, List<int> bytes) async =>
      InventoryPreview.fromMap(
        Map<String, dynamic>.from(
          await _rpc('inventory_prepare', {
            'selected_pharmacy_id': pharmacyId,
            'items': parseInventoryCsv(bytes),
            'source_kind': 'csv',
          }) as Map,
        ),
      );
  @override
  Future<InventoryPreview> fetchMysqlDemo(String pharmacyId) async {
    try {
      final r = await client.functions
          .invoke('inventory-source', body: {'pharmacy_id': pharmacyId})
          .timeout(const Duration(seconds: 12));
      return InventoryPreview.fromMap(Map<String, dynamic>.from(r.data as Map));
    } catch (_) {
      throw const InventoryException(
        'MySQL 모의 연동 서버를 확인하지 못했어요. 서버 연동 설정 또는 연결을 확인해 주세요. CSV 가져오기는 별도로 이용할 수 있어요.',
      );
    }
  }

  @override
  Future<InventoryCommitResult> commit(String batchId) async => InventoryCommitResult.fromMap(
    Map<String, dynamic>.from(await _rpc('inventory_commit', {'target_batch': batchId}) as Map),
  );
}
