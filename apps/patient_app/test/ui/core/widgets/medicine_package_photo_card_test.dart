import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/medicine_photo.dart';
import 'package:yakri_patient/ui/core/widgets/medicine_photo_reference.dart';

void main() {
  testWidgets('package preview preserves crop ratio and opens uncut source at large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final photo = MedicinePackagePhoto.tryParse({
      'itemSeq': '200000001',
      'imageUrl': 'https://example.com/box.png',
      'sourceUrl': 'https://example.com/product',
      'rightsEvidence': 'fixture permission',
      'reviewedAt': '2026-09-26',
      'packageLabel': '500mg · 10정',
      'width': 1000,
      'height': 800,
      'crop': [0.1, 0.1, 0.8, 0.8],
    })!;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(child: MedicinePackagePhotoCard(photo: photo)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final frame = tester.widget<Positioned>(find.byType(Positioned).first);
    expect(frame.left, -100);
    expect(frame.top, -80);
    expect(frame.width, 1000);
    expect(frame.height, 800);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('포장 원본·출처 보기'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('출처: https://example.com/product'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
