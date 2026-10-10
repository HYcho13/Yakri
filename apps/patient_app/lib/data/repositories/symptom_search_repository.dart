import 'package:yakri_patient/domain/models/symptom_medicine.dart';

abstract interface class SymptomSearchRepository {
  Future<SymptomSearchResult> search(SymptomKeyword symptom);
}

class SymptomSearchException implements Exception {
  const SymptomSearchException(this.message);
  final String message;
}

class UnavailableSymptomSearchRepository implements SymptomSearchRepository {
  const UnavailableSymptomSearchRepository();
  @override
  Future<SymptomSearchResult> search(SymptomKeyword symptom) async {
    throw const SymptomSearchException('공식 효능 정보 연결을 준비 중이에요. 약품명 검색을 이용해 주세요.');
  }
}
