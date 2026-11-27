import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/widgets/official_medicine_information_link.dart';

void main() {
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  for (final succeeds in [true, false]) {
    testWidgets('opens the fixed official URL from an explicit tap ($succeeds)', (tester) async {
      final calls = <MethodCall>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return succeeds;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: OfficialMedicineInformationLink())),
      );
      expect(calls, isEmpty);
      expect(find.byType(Image), findsNothing);
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text('식약처에서 의약품 정보 확인'));
      await tester.pumpAndSettle();

      expect(calls.single.method, 'launch');
      expect(calls.single.arguments['url'], 'https://nedrug.mfds.go.kr/searchDrug');
      expect(calls.single.arguments['useSafariVC'], isFalse);
      expect(
        find.textContaining('식약처 페이지를 열지 못했어요'),
        succeeds ? findsNothing : findsOneWidget,
      );
    });
  }
}
