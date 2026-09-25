import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/features/search/views/visit_flow_screen.dart';

void main() {
  testWidgets('전화 없이 방문 시간과 방문 진행 화면까지 이동한다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: VisitConfirmationScreen(response: _response())),
    );

    expect(find.text('방문 전에 전화로 한 번 더 확인하세요.'), findsOneWidget);
    final withoutCall = find.byKey(const Key('visit-without-call'));
    await tester.scrollUntilVisible(withoutCall, 240);
    await tester.tap(withoutCall);
    await tester.pumpAndSettle();
    expect(find.textContaining('언제 방문하세요?'), findsOneWidget);
    expect(find.textContaining('연락처와 정확한 위치는 약국에 전달하지 않습니다'), findsOneWidget);

    await tester.tap(find.text('30분 후'));
    final startVisit = find.byKey(const Key('start-visit-button'));
    await tester.scrollUntilVisible(startVisit, 240);
    await tester.tap(startVisit);
    await tester.pumpAndSettle();

    expect(find.text('30'), findsOneWidget);
    expect(find.text('원본 처방전 제출'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('complete-visit-button')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('complete-visit-button')), findsOneWidget);
  });
}

PharmacyInquiryResponse _response() => PharmacyInquiryResponse(
  id: 'response-1',
  inquiryId: 'inquiry-1',
  pharmacy: const InquiryPharmacy(
    id: 'pharmacy-1',
    displayName: '새봄약국',
    address: '서울시 강남구 테헤란로 1',
    distanceMeters: 450,
    phoneNumber: '0212345678',
  ),
  status: PharmacyInquiryResponseStatus.allAvailable,
  respondedAt: DateTime.now().subtract(const Duration(minutes: 4)),
  expiresAt: DateTime.now().add(const Duration(minutes: 6)),
  items: const [
    PharmacyInquiryResponseItem(
      inquiryItemId: 1,
      status: InquiryItemResponseStatus.available,
    ),
  ],
);
