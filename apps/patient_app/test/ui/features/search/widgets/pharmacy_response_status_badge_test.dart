import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/pharmacy_response.dart';
import 'package:yakri_patient/ui/features/search/widgets/pharmacy_response_status_badge.dart';

void main() {
  group('PharmacyResponseStatusBadge', () {
    testWidgets('shows a distinct icon for each status so color is not the only signal', (
      tester,
    ) async {
      for (final status in PharmacyResponseStatus.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PharmacyResponseStatusBadge(status: status, label: '테스트 라벨'),
            ),
          ),
        );

        expect(find.text('테스트 라벨'), findsOneWidget);
        expect(find.byType(Icon), findsOneWidget);
      }
    });

    testWidgets('originalAvailable, consultationAvailable, checkNeeded use different icons', (
      tester,
    ) async {
      final icons = <IconData>{};
      for (final status in PharmacyResponseStatus.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PharmacyResponseStatusBadge(status: status, label: '라벨'),
            ),
          ),
        );
        final icon = tester.widget<Icon>(find.byType(Icon));
        icons.add(icon.icon!);
      }
      expect(icons.length, PharmacyResponseStatus.values.length);
    });

    testWidgets('exposes a single semantics node describing the status', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PharmacyResponseStatusBadge(
              status: PharmacyResponseStatus.originalAvailable,
              label: '원처방약 있음',
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('조제 상태: 원처방약 있음'), findsOneWidget);
      handle.dispose();
    });
  });

  group('PharmacySourceTag', () {
    testWidgets('always shows the manual-response disclaimer text', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: PharmacySourceTag())),
      );

      expect(find.text('약국 직접 응답'), findsOneWidget);
    });
  });
}
