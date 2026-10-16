import 'dart:io';
import 'dart:typed_data';

import 'package:yakri_patient/data/services/prescription_private_preview.dart';
import 'package:yakri_patient/ui/features/search/views/prescription_batch_search_screen.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/data/repositories/prescription_ocr_repository.dart';
import 'package:yakri_patient/domain/models/prescription_scan.dart';
import 'package:yakri_patient/domain/models/medicine_catalog_item.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/search/views/prescription_flow_screen.dart';

import '../../../../support/fakes.dart';

class _FakeOcrRepository implements PrescriptionOcrRepository {
  _FakeOcrRepository(this.result);
  final PrescriptionScanResult? result;
  MedicineScanSource? lastSource;

  @override
  Future<PrescriptionScanResult?> captureAndRecognize({
    MedicineScanSource source = MedicineScanSource.prescription,
  }) async {
    lastSource = source;
    return result;
  }
}

MedicineCatalogItem _catalogItem(String name, String code) => MedicineCatalogItem(
  productCode: code,
  displayName: name,
  category: 'prescription',
  mappingConfidence: 'verified',
  dataSource: 'test',
  dataSourceVersion: 'test',
  syncedAt: DateTime(2026),
);

void main() {
  late Uint8List obscuredPreview;
  setUpAll(() async {
    obscuredPreview = (await const PrescriptionPrivatePreview().obscure(
      await File('assets/images/app_icon_light.png').readAsBytes(),
    ))!;
  });

  testWidgets('약봉투 촬영 후보도 공식 제품 선택 화면으로 이어진다', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    final ocr = _FakeOcrRepository(
      PrescriptionScanResult(medicineNames: ['타이레놀정 500mg'], redactedLineCount: 2),
    );
    final catalog = FakeMedicineCatalogRepository(
      results: [_catalogItem('타이레놀정 500mg 공식제품', 'BAG-001')],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: PrescriptionFlowScreen(
          ocrRepository: ocr,
          pharmacyRepository: const MockPharmacyRepository(),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: catalog,
        ),
      ),
    );

    final bagButton = find.byKey(const Key('start-medicine-bag-camera-button'));
    await tester.scrollUntilVisible(bagButton, 300);
    await tester.ensureVisible(bagButton);
    await tester.pumpAndSettle();
    await tester.tap(bagButton);
    await tester.pumpAndSettle();
    expect(ocr.lastSource, MedicineScanSource.medicineBag);
    expect(find.text('사진은 가리고\n약품명만 추렸어요'), findsOneWidget);

    final privacyButton = find.byKey(const Key('confirm-prescription-privacy-button'));
    await tester.scrollUntilVisible(privacyButton, 300);
    await tester.tap(privacyButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-prescription-list-button')));
    await tester.pumpAndSettle();
    expect(find.byType(PrescriptionBatchSearchScreen), findsOneWidget);
    expect(find.text('약봉투 약품 찾기'), findsOneWidget);
    final scrollable = find.descendant(
      of: find.byKey(const Key('prescription-batch-search')),
      matching: find.byType(Scrollable),
    );
    final officialProduct = find.byKey(const Key('prescription-batch-result-0-BAG-001'));
    await tester.dragUntilVisible(officialProduct, scrollable, const Offset(0, -250));
    await tester.tap(officialProduct);
    await tester.pumpAndSettle();
    final continueButton = find.byKey(const Key('prescription-batch-continue'));
    await tester.dragUntilVisible(continueButton, scrollable, const Offset(0, -250));
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    final setup = tester.widget<InquirySetupScreen>(find.byType(InquirySetupScreen));
    expect(setup.medicineItems?.single.productCode, 'BAG-001');
  });

  testWidgets('가린 작은 미리보기만 확인 단계에 보이고 다음 단계에서 사라진다', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: PrescriptionFlowScreen(
          ocrRepository: _FakeOcrRepository(
            PrescriptionScanResult(
              medicineNames: ['타이레놀정 500mg'],
              redactedLineCount: 1,
              obscuredPreviewPng: obscuredPreview,
            ),
          ),
          pharmacyRepository: const MockPharmacyRepository(),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
        ),
      ),
    );
    await tester.scrollUntilVisible(find.byKey(const Key('start-prescription-camera-button')), 300);
    await tester.tap(find.byKey(const Key('start-prescription-camera-button')));
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('confirm-prescription-privacy-button')),
      300,
    );
    await tester.ensureVisible(find.byKey(const Key('confirm-prescription-privacy-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-prescription-privacy-button')));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('Unknown OCR name must resolve in catalog before inquiry setup', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: PrescriptionFlowScreen(
          ocrRepository: _FakeOcrRepository(
            PrescriptionScanResult(medicineNames: ['타이레눌'], redactedLineCount: 0),
          ),
          pharmacyRepository: const MockPharmacyRepository(),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
        ),
      ),
    );
    await tester.scrollUntilVisible(find.byKey(const Key('start-prescription-camera-button')), 300);
    await tester.tap(find.byKey(const Key('start-prescription-camera-button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('confirm-prescription-privacy-button')),
      300,
    );
    await tester.tap(find.byKey(const Key('confirm-prescription-privacy-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-prescription-list-button')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.byType(PrescriptionBatchSearchScreen), findsOneWidget);
    expect(find.byType(InquirySetupScreen), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('prescription-batch-continue'))).onPressed,
      isNull,
    );
  });

  testWidgets('촬영 뒤 복수 약품과 민감정보 제외 수를 확인한다', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: PrescriptionFlowScreen(
          ocrRepository: _FakeOcrRepository(
            PrescriptionScanResult(
              medicineNames: ['타이레놀정 500mg', '세파클러캡슐 250mg'],
              redactedLineCount: 3,
            ),
          ),
          pharmacyRepository: const MockPharmacyRepository(delay: Duration.zero),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
        ),
      ),
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('start-prescription-camera-button')),
      300,
    );
    await tester.tap(find.byKey(const Key('start-prescription-camera-button')));
    await tester.pumpAndSettle();

    expect(find.text('사진은 가리고\n약품명만 추렸어요'), findsOneWidget);
    expect(find.text('원본 전체 가림'), findsOneWidget);
    expect(find.byKey(const Key('obscured-prescription-preview')), findsOneWidget);
    expect(find.text('3개'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('confirm-prescription-privacy-button')),
      300,
    );
    await tester.tap(find.byKey(const Key('confirm-prescription-privacy-button')));
    await tester.pumpAndSettle();

    expect(find.text('타이레놀정 500mg'), findsOneWidget);
    expect(find.text('세파클러캡슐 250mg'), findsOneWidget);
    expect(find.textContaining('3개 줄'), findsOneWidget);
    expect(find.byKey(const Key('confirm-prescription-list-button')), findsOneWidget);
  });

  testWidgets('OCR 후보 3개를 한 화면에서 선택해 문의에 3개 제품 코드를 전달한다', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    final catalog = FakeMedicineCatalogRepository(
      results: [
        _catalogItem('첫약 공식제품', 'P0'),
        _catalogItem('둘째약 공식제품', 'P1'),
        _catalogItem('셋째약 공식제품', 'P2'),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: PrescriptionFlowScreen(
          ocrRepository: _FakeOcrRepository(
            PrescriptionScanResult(
              medicineNames: ['첫약', '둘째약', '셋째약'],
              redactedLineCount: 1,
            ),
          ),
          pharmacyRepository: const MockPharmacyRepository(),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: catalog,
        ),
      ),
    );
    await tester.scrollUntilVisible(find.byKey(const Key('start-prescription-camera-button')), 300);
    await tester.tap(find.byKey(const Key('start-prescription-camera-button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('confirm-prescription-privacy-button')),
      300,
    );
    await tester.tap(find.byKey(const Key('confirm-prescription-privacy-button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('confirm-prescription-list-button')), 300);
    await tester.tap(find.byKey(const Key('confirm-prescription-list-button')));
    await tester.pumpAndSettle();

    expect(find.byType(PrescriptionBatchSearchScreen), findsOneWidget);
    expect(catalog.searchCount, 3);
    final scrollable = find.descendant(
      of: find.byKey(const Key('prescription-batch-search')),
      matching: find.byType(Scrollable),
    );
    for (var index = 0; index < 3; index++) {
      final result = find.byKey(Key('prescription-batch-result-$index-P$index'));
      await tester.dragUntilVisible(result, scrollable, const Offset(0, -250));
      await tester.tap(result);
      await tester.pumpAndSettle();
    }
    final continueButton = find.byKey(const Key('prescription-batch-continue'));
    await tester.dragUntilVisible(continueButton, scrollable, const Offset(0, -250));
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    final setup = tester.widget<InquirySetupScreen>(find.byType(InquirySetupScreen));
    expect(setup.medicineItems?.map((item) => item.productCode).toList(), ['P0', 'P1', 'P2']);
  });

  testWidgets('320px와 글자 2배에서도 촬영 CTA와 결과 CTA에 도달한다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: PrescriptionFlowScreen(
            ocrRepository: _FakeOcrRepository(
              PrescriptionScanResult(
                medicineNames: ['아주 긴 테스트 의약품 이름 정 500밀리그램'],
                redactedLineCount: 1,
                obscuredPreviewPng: obscuredPreview,
              ),
            ),
            pharmacyRepository: const MockPharmacyRepository(delay: Duration.zero),
            authRepository: auth,
            agreementRepository: FakeAgreementRepository(),
          ),
        ),
      ),
    );

    await tester.scrollUntilVisible(find.byKey(const Key('start-prescription-camera-button')), 300);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('start-prescription-camera-button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('confirm-prescription-privacy-button')),
      300,
    );
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key('confirm-prescription-privacy-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-prescription-privacy-button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('confirm-prescription-list-button')), 300);
    expect(tester.takeException(), isNull);
  });
}
