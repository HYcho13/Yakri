import 'package:file_selector/file_selector.dart';
import 'package:yakri_patient/data/repositories/pharmacy_inventory_repository.dart';
import 'package:yakri_patient/data/services/inventory_csv_parser.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';

class SyntheticDemoInventory implements PharmacyInventoryRepository {
  SyntheticDemoInventory(this.pharmacy, List<MedicineCatalogItem> catalog)
    : _catalog = {for (final item in catalog) item.productCode: item} {
    final now = DateTime.now();
    for (final item in catalog) {
      _stock[item.productCode] = InventoryItem(
        code: item.productCode,
        name: item.displayName,
        quantity: 14,
        unit: '정',
        asOf: now,
        source: 'csv',
      );
    }
  }

  final InquiryPharmacy pharmacy;
  final Map<String, MedicineCatalogItem> _catalog;
  final _stock = <String, InventoryItem>{};
  final _applied = <String>{};
  InventoryPreview? _preview;
  int _nextBatch = 0;

  @override
  Future<List<InventoryPharmacy>> pharmacies() async => [
    InventoryPharmacy(pharmacy.id, pharmacy.displayName),
  ];

  void _scope(String pharmacyId) {
    if (pharmacyId != pharmacy.id) throw const InventoryException('시연 약국을 선택해 주세요.');
  }

  @override
  Future<InventoryPage> list(String pharmacyId, {String search = '', int offset = 0}) async {
    _scope(pharmacyId);
    final matches = _stock.values
        .where((item) => item.name.contains(search) || item.code.contains(search))
        .toList();
    return InventoryPage(matches.skip(offset).take(50).toList(), matches.length);
  }

  @override
  Future<InventoryPreview?> pickCsv(String pharmacyId) async {
    _scope(pharmacyId);
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: '재고 CSV', extensions: ['csv'], mimeTypes: ['text/csv']),
      ],
    );
    if (file == null) return null;
    return prepareCsv(pharmacyId, await file.readAsBytes());
  }

  @override
  Future<InventoryPreview> prepareCsv(String pharmacyId, List<int> bytes) async {
    _scope(pharmacyId);
    _preview = null;
    final input = parseInventoryCsv(bytes);
    final now = DateTime.now();
    final rows = <InventoryItem>[];
    final errors = <String>[];
    final seen = <String>{};
    for (final (index, row) in input.indexed) {
      final code = row['product_code']!;
      final medicine = _catalog[code];
      final quantity = int.tryParse(row['quantity']!);
      final asOf = DateTime.tryParse(row['as_of']!);
      final unit = row['unit']!;
      if (!seen.add(code) ||
          medicine == null ||
          medicine.displayName != row['display_name'] ||
          quantity == null ||
          quantity < 0 ||
          quantity > 1000000000 ||
          asOf == null ||
          asOf.isAfter(now) ||
          unit.isEmpty ||
          unit.length > 20) {
        errors.add('${index + 1}행: 중복 코드, 시연 품목, 수량, 단위 및 기준시각을 확인해 주세요.');
      } else {
        rows.add(
          InventoryItem(
            code: code,
            name: medicine.displayName,
            quantity: quantity,
            unit: unit,
            asOf: asOf,
            source: 'csv',
          ),
        );
      }
    }
    return _preview = InventoryPreview(
      batchId: errors.isEmpty && rows.isNotEmpty ? 'synthetic-${++_nextBatch}' : null,
      rows: rows,
      errors: errors,
      source: 'csv',
    );
  }

  @override
  Future<InventoryCommitResult> commit(String batchId) async {
    if (_applied.contains(batchId)) return const InventoryCommitResult(0, alreadyApplied: true);
    final preview = _preview;
    if (preview == null || !preview.canCommit || preview.batchId != batchId) {
      throw const InventoryException('현재 시연용 재고 미리보기를 다시 확인해 주세요.');
    }
    for (final item in preview.rows) {
      _stock[item.code] = item;
    }
    _applied.add(batchId);
    return InventoryCommitResult(preview.rows.length);
  }

  @override
  Future<InventoryPreview> fetchMysqlDemo(String pharmacyId) async =>
      throw const InventoryException('합성 시연에서는 CSV를 사용해 주세요.');
}
