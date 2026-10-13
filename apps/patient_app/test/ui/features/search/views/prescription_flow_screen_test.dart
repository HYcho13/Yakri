import 'dart:io';
import 'dart:typed_data';

import 'package:yakri_patient/data/services/prescription_private_preview.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/data/repositories/prescription_ocr_repository.dart';
import 'package:yakri_patient/domain/models/prescription_scan.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/search/views/prescription_flow_screen.dart';

import '../../../../support/fakes.dart';

class _FakeOcrRepository implements PrescriptionOcrRepository {
  const _FakeOcrRepository(this.result);
  final PrescriptionScanResult? result;

  @override
  Future<PrescriptionScanResult?> captureAndRecognize() async => result;
}

void main() {
  late Uint8List obscuredPreview;
  setUpAll(() async {
    obscuredPreview = (await const PrescriptionPrivatePreview().obscure(
      await File('assets/images/app_icon_light.png').readAsBytes(),
    ))!;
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
    expect(find.byType(MedicineSearchScreen), findsOneWidget);
    expect(find.byType(InquirySetupScreen), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('start-inquiry-button'))).onPressed,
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

    expect(find.text('개인정보로 보이는\n줄을 제외했어요'), findsOneWidget);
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
    await tester.tap(find.byKey(const Key('confirm-prescription-privacy-button')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('confirm-prescription-list-button')), 300);
    expect(tester.takeException(), isNull);
  });
}
