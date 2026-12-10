import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/pharmacy_inventory_repository.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';

import 'demo_inventory.dart';

/// Isolated, in-memory session for the published synthetic Flutter preview.
class SyntheticDemoRepository extends ChangeNotifier
    implements
        DemoInquiryRepository,
        StaffAccountRepository,
        MedicineCatalogRepository,
        PharmacyInventoryProvider {
  static const pharmacy = InquiryPharmacy(
    id: 'synthetic-1',
    displayName: '약리 시연 온누리약국',
    address: '합성 데이터 시연용 약국',
    distanceMeters: 210,
  );

  static final catalog = <MedicineCatalogItem>[
    MedicineCatalogItem(
      productCode: '646901120',
      displayName: '타이레놀8시간이알서방정(아세트아미노펜)',
      strength: '0.65g/1정',
      category: '일반의약품',
      mappingConfidence: 'verified',
      dataSource: 'synthetic_demo',
      dataSourceVersion: '1',
      syncedAt: DateTime.utc(2026, 12),
    ),
  ];

  static const _statuses = {'available', 'consultation_possible', 'unavailable', 'checking'};
  final _inquiries = <String, StaffInquiry>{};
  int _nextId = 0;
  @override
  final inventory = SyntheticDemoInventory(pharmacy, catalog);

  bool get hasInquiries => _inquiries.isNotEmpty;
  bool get hasFreshReply => _inquiries.values.any(
    (item) => item.record.phaseAt(DateTime.now()) == DemoInquiryPhase.responseReady,
  );

  void expireLastReply() {
    final last = _inquiries.values
        .toList()
        .reversed
        .where((item) => item.record.phaseAt(DateTime.now()) == DemoInquiryPhase.responseReady)
        .firstOrNull;
    if (last == null) return;
    _replace(last, last.record.status, responseExpiresAt: DateTime.now());
  }

  @override
  bool get isConfigured => true;

  @override
  Future<List<MedicineCatalogItem>> search(String query, {int limit = 20}) async =>
      catalog.where((medicine) => medicine.displayName.contains(query.trim())).take(limit).toList();

  @override
  Future<DemoInquiry> sendDemo(InquiryDraft draft, String pharmacyId) async {
    if (pharmacyId != pharmacy.id ||
        draft.medicineItems.isEmpty ||
        draft.medicineItems.any(
          (item) => !catalog.any(
            (product) =>
                product.productCode == item.productCode && product.displayName == item.displayName,
          ),
        )) {
      throw const InquiryRepositoryException('시연용 품목과 약국을 선택해 주세요.');
    }
    final now = DateTime.now();
    final id = '시연-${++_nextId}';
    final record = DemoInquiry(
      id: id,
      pharmacyName: pharmacy.displayName,
      status: 'queued',
      createdAt: now,
      expiresAt: now.add(const Duration(minutes: 10)),
    );
    _inquiries[id] = StaffInquiry(
      record: record,
      medicineNames: [for (final item in draft.medicineItems) item.displayName],
      medicineCodes: [for (final item in draft.medicineItems) item.productCode],
    );
    notifyListeners();
    return record;
  }

  StaffInquiry _require(String id) {
    final inquiry = _inquiries[id];
    if (inquiry == null) throw const InquiryRepositoryException('시연 문의를 찾지 못했어요.');
    return inquiry;
  }

  DemoInquiry _replace(
    StaffInquiry previous,
    String status, {
    DateTime? receivedAt,
    DateTime? respondedAt,
    DateTime? responseExpiresAt,
    List<DemoMedicineResponse>? responses,
  }) {
    final old = previous.record;
    final updated = DemoInquiry(
      id: old.id,
      pharmacyName: old.pharmacyName,
      status: status,
      createdAt: old.createdAt,
      expiresAt: old.expiresAt,
      receivedAt: receivedAt ?? old.receivedAt,
      respondedAt: respondedAt ?? old.respondedAt,
      responseExpiresAt: responseExpiresAt ?? old.responseExpiresAt,
      responses: responses ?? old.responses,
    );
    _inquiries[old.id] = StaffInquiry(
      record: updated,
      medicineNames: previous.medicineNames,
      medicineCodes: previous.medicineCodes,
      responseOrigin: updated.status == 'responded' ? 'staff_manual' : null,
    );
    notifyListeners();
    return updated;
  }

  @override
  Future<DemoInquiry> fetchDemo(String id) async => _require(id).record;

  @override
  Future<DemoInquiry> cancelDemo(String id) async {
    final inquiry = _require(id);
    if (inquiry.record.phaseAt(DateTime.now()) != DemoInquiryPhase.waitingReceipt) {
      throw const InquiryRepositoryException('접수 전 문의만 취소할 수 있어요.');
    }
    return _replace(inquiry, 'cancelled');
  }

  @override
  Future<StaffAccountContext> accountContext() async => StaffAccountContext(
    canRespond: true,
    accountRole: 'project_operator',
    pharmacyNames: [pharmacy.displayName],
  );

  @override
  Future<List<StaffPharmacy>> pharmacies() async => [
    StaffPharmacy(
      id: pharmacy.id,
      name: pharmacy.displayName,
      pendingCount: _inquiries.values.where((item) => item.record.status == 'queued').length,
    ),
  ];

  @override
  Future<List<StaffInquiry>> inquiries(String pharmacyId) async =>
      pharmacyId == pharmacy.id ? _inquiries.values.toList().reversed.toList() : [];

  @override
  Future<void> receive(String inquiryId) async {
    final inquiry = _require(inquiryId);
    final now = DateTime.now();
    if (inquiry.record.phaseAt(now) == DemoInquiryPhase.waitingReceipt) {
      _replace(inquiry, 'received', receivedAt: now);
    }
  }

  @override
  Future<void> respond(String inquiryId, List<String> statuses) async {
    final inquiry = _require(inquiryId);
    final now = DateTime.now();
    final phase = inquiry.record.phaseAt(now);
    if ((phase != DemoInquiryPhase.waitingReceipt && phase != DemoInquiryPhase.waitingResponse) ||
        statuses.length != inquiry.medicineNames.length ||
        statuses.any((status) => !_statuses.contains(status))) {
      throw const InquiryRepositoryException('응답할 수 있는 문의의 모든 품목 상태를 선택해 주세요.');
    }
    _replace(
      inquiry,
      'responded',
      receivedAt: inquiry.record.receivedAt ?? now,
      respondedAt: now,
      responseExpiresAt: now.add(const Duration(minutes: 10)),
      responses: [
        for (var i = 0; i < statuses.length; i++)
          DemoMedicineResponse(name: inquiry.medicineNames[i], status: statuses[i]),
      ],
    );
  }

  @override
  Future<bool> staffIntent(String email) async => false;

  @override
  Future<void> saveStaffIntent(String email, bool staff) async {}

  @override
  Future<void> submitRegistration({
    required String pharmacyName,
    required String address,
    required String credentialKind,
    required String credentialNumber,
    required bool consent,
    String? applicantName,
    String? contactPhone,
    String? birthDate,
    bool birthConsent = false,
    String? licenseObject,
    String? affiliationObject,
  }) async => throw const InquiryRepositoryException('합성 시연에서는 가입을 진행하지 않아요.');
}
