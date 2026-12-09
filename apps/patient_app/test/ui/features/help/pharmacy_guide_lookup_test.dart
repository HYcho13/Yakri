import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/pharmacy_guide_repository.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/ui/features/help/models/service_help.dart';
import 'package:yakri_patient/ui/features/help/views/pharmacy_guide_lookup_screen.dart';

class GuideFixture implements PharmacyGuideRepository, MedicineCatalogRepository {
  String? pharmacyName;
  String? productCode;

  @override
  bool get isConfigured => true;

  @override
  Future<List<MedicineCatalogItem>> search(String query, {int limit = 20}) async => [
    MedicineCatalogItem(
      productCode: '955551327',
      displayName: '합성 검색 품목',
      category: '일반의약품',
      mappingConfidence: 'verified',
      dataSource: 'qa',
      dataSourceVersion: '1',
      syncedAt: DateTime.utc(2026),
    ),
  ];

  @override
  Future<List<PharmacyGuideRecord>> lookupPharmacyGuide(
    String pharmacyName, {
    String? productCode,
  }) async {
    this.pharmacyName = pharmacyName;
    this.productCode = productCode;
    final timestamp = DateTime.utc(2026, 12, 9);
    return [
      PharmacyGuideRecord(
        name: pharmacyName,
        address: '합성 주소',
        hours: '월~금 09:00–18:00',
        hoursConfirmedAt: timestamp,
        stock: productCode == null ? RecordedStock.unknown : RecordedStock.available,
        stockAsOf: productCode == null ? null : timestamp,
      ),
    ];
  }
}

void main() {
  test('opening and closing questions route to the pharmacy information entry', () {
    expect(classifyServiceHelp('약국 몇 시에 문 닫나요?'), ServiceHelpIntent.pharmacyHours);
    expect(classifyServiceHelp('What are the opening hours?'), ServiceHelpIntent.pharmacyHours);
  });

  testWidgets('looks up hours and stock using the selected official product code', (tester) async {
    final fixture = GuideFixture();
    await tester.pumpWidget(
      MaterialApp(
        home: PharmacyGuideLookupScreen(repository: fixture, catalog: fixture),
      ),
    );
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '합성 약국');
    await tester.enterText(fields.at(1), '합성 품목');
    await tester.pump();
    await tester.tap(find.text('공식 약품 검색'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('합성 검색 품목'));
    await tester.pumpAndSettle();
    final lookup = find.text('공개 정보 확인');
    await tester.ensureVisible(lookup);
    await tester.tap(lookup);
    await tester.pumpAndSettle();

    expect(fixture.pharmacyName, '합성 약국');
    expect(fixture.productCode, '955551327');
    final result = find.text('CSV 기록상 보유');
    await tester.scrollUntilVisible(result, 160, scrollable: find.byType(Scrollable).first);
    expect(result, findsOneWidget);
    expect(find.text('월~금 09:00–18:00'), findsOneWidget);
    expect(find.text('재고 기록 기준 · 2026-12-09 09:00 KST'), findsOneWidget);
  });
}
