class MedicineCatalogItem {
  const MedicineCatalogItem({
    required this.productCode,
    required this.displayName,
    required this.category,
    required this.mappingConfidence,
    required this.dataSource,
    required this.dataSourceVersion,
    required this.syncedAt,
    this.ingredientCode,
    this.ingredientName,
    this.dosageForm,
    this.strength,
    this.manufacturer,
  });

  factory MedicineCatalogItem.fromMap(Map<String, dynamic> map) {
    return MedicineCatalogItem(
      productCode: map['product_code'] as String,
      displayName: map['display_name'] as String,
      ingredientCode: map['ingredient_code'] as String?,
      ingredientName: map['ingredient_name'] as String?,
      dosageForm: map['dosage_form'] as String?,
      strength: map['strength'] as String?,
      manufacturer: map['manufacturer'] as String?,
      category: map['category'] as String,
      mappingConfidence: map['mapping_confidence'] as String,
      dataSource: map['data_source'] as String,
      dataSourceVersion: map['data_source_version'] as String,
      syncedAt: DateTime.parse(map['synced_at'] as String),
    );
  }

  final String productCode;
  final String displayName;
  final String? ingredientCode;
  final String? ingredientName;
  final String? dosageForm;
  final String? strength;
  final String? manufacturer;
  final String category;
  final String mappingConfidence;
  final String dataSource;
  final String dataSourceVersion;
  final DateTime syncedAt;

  String get supportingLabel {
    return [
      ingredientName,
      strength,
      manufacturer,
    ].whereType<String>().where((value) => value.trim().isNotEmpty).join(' · ');
  }
}
