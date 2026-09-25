import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';
import 'package:yakri_patient/ui/features/search/views/prescription_review_screen.dart';

import '../../../../support/fakes.dart';

void main() {
  testWidgets('핵심 문의 버튼은 스크롤 영역 밖 하단에 고정된다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: MedicineSearchScreen(
          repository: const MockPharmacyRepository(),
          authRepository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
        ),
      ),
    );
    await tester.pump();

    final button = find.byKey(const Key('start-inquiry-button'));
    expect(button, findsOneWidget);

    // 스크롤 영역 안에 있으면 키보드나 긴 결과 목록에 밀려 가려진다.
    expect(
      find.descendant(of: find.byType(ListView), matching: button),
      findsNothing,
    );

    // 그리고 스크롤 영역보다 아래에 놓여야 하단 고정 바다.
    final listBottom = tester.getRect(find.byType(ListView)).bottom;
    expect(tester.getRect(button).top, greaterThanOrEqualTo(listBottom));
  });

  testWidgets('처방전 약품 수정 버튼은 48x48dp 이상의 독립 타깃이다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: PrescriptionReviewScreen(
          repository: const MockPharmacyRepository(),
          authRepository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
        ),
      ),
    );
    await tester.pump();

    final editButton = find.byKey(const Key('edit-prescription-medicine-button'));
    final size = tester.getSize(editButton);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));

    // 카드 전체가 탭 영역이면 어떤 항목을 조작하는지 모호해진다.
    expect(find.byType(ListTile), findsNothing);
  });
}
