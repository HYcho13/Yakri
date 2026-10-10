import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';

class SupabaseMedicineCatalogRepository implements MedicineCatalogRepository {
  const SupabaseMedicineCatalogRepository(this._client);

  final SupabaseClient _client;

  @override
  bool get isConfigured => true;

  @override
  Future<List<MedicineCatalogItem>> search(
    String query, {
    int limit = 20,
  }) async {
    final normalizedQuery = query.trim();
    if (normalizedQuery.length < 2) return const [];

    try {
      final response = await _client.rpc<List<dynamic>>(
        'search_medicines',
        params: {
          'search_query': normalizedQuery,
          'result_limit': limit.clamp(1, 50),
        },
      );
      return List.unmodifiable(
        response.map(
          (row) => MedicineCatalogItem.fromMap(
            Map<String, dynamic>.from(row as Map),
          ),
        ),
      );
    } catch (_) {
      throw const MedicineCatalogRepositoryException(
        '약품 기준정보를 불러오지 못했어요. 연결을 확인한 뒤 기준정보를 다시 검색해 주세요.',
      );
    }
  }
}
