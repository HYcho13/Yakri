import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';

abstract interface class MedicineCatalogRepository {
  bool get isConfigured;

  Future<List<MedicineCatalogItem>> search(String query, {int limit = 20});
}

class MedicineCatalogRepositoryException implements Exception {
  const MedicineCatalogRepositoryException(this.message);

  final String message;
}
