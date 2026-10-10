import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';

class UnavailableMedicineCatalogRepository implements MedicineCatalogRepository {
  const UnavailableMedicineCatalogRepository();

  @override
  bool get isConfigured => false;

  @override
  Future<List<MedicineCatalogItem>> search(
    String query, {
    int limit = 20,
  }) async {
    throw const MedicineCatalogRepositoryException(
      '검색 서버가 연결되지 않았어요. 연결을 확인한 뒤 기준정보를 다시 검색해 주세요.',
    );
  }
}
