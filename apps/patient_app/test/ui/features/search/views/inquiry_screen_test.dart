import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/pharmacy_repository.dart';
import 'package:yakri_patient/domain/models/pharmacy_response.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_screen.dart';

void main() {
  testWidgets('inquiry shows a dedicated state when no pharmacy responds', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: InquiryScreen(
          medicineName: '테스트정 500mg',
          repository: _EmptyPharmacyRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('inquiry-empty-results')), findsOneWidget);
    expect(find.text('아직 확인된 응답이 없어요'), findsOneWidget);
    expect(find.text('0곳이 응답했어요'), findsNothing);
    expect(find.textContaining('주변 약국에 직접 전화'), findsOneWidget);
    expect(find.textContaining('최종 조제 가능 여부'), findsOneWidget);
  });
}

class _EmptyPharmacyRepository implements PharmacyRepository {
  const _EmptyPharmacyRepository();

  @override
  Future<List<PharmacyResponse>> requestAvailability(
    String medicineName,
  ) async => const [];
}
