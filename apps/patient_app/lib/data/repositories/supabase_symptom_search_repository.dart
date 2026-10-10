import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/symptom_search_repository.dart';
import 'package:yakri_patient/domain/models/symptom_medicine.dart';

class SupabaseSymptomSearchRepository implements SymptomSearchRepository {
  const SupabaseSymptomSearchRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<SymptomSearchResult> search(SymptomKeyword symptom) async {
    try {
      final response = await _client.functions
          .invoke(
            'symptom-search',
            method: HttpMethod.get,
            queryParameters: {'symptom': symptom.searchTerm},
          )
          .timeout(const Duration(seconds: 35));
      final map = Map<String, dynamic>.from(response.data as Map);
      if (map['symptom'] != symptom.searchTerm) throw const FormatException();
      final result = SymptomSearchResult.fromMap(map);
      if (result.items.any((item) => !item.efficacy.contains(symptom.searchTerm))) {
        throw const FormatException();
      }
      return result;
    } on FunctionException catch (error) {
      if (error.details is Map && (error.details as Map)['code'] == 'not_configured') {
        throw const SymptomSearchException('공식 효능 정보 연결을 준비 중이에요. 약품명 검색을 이용해 주세요.');
      }
      throw const SymptomSearchException('효능 정보를 불러오지 못했어요. 잠시 후 다시 시도해 주세요.');
    } catch (_) {
      throw const SymptomSearchException('인터넷 연결을 확인하고 다시 시도해 주세요.');
    }
  }
}
