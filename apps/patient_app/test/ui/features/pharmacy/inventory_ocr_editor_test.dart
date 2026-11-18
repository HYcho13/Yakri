import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/domain/models/inventory_ocr_draft.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/inventory_ocr_editor.dart';

void main() {
  testWidgets('editing a draft requires renewed verification and submits only on explicit action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var submissions = 0;
    List<InventoryOcrDraftRow>? submitted;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InventoryOcrEditor(
            initialRows: const [
              InventoryOcrDraftRow(code: '000123456', name: '시험약', quantity: '12', unit: '정'),
            ],
            error: () => '서버 코드 불일치',
            onValidate: (rows, time) async {
              submissions++;
              submitted = rows;
              return false;
            },
          ),
        ),
      ),
    );
    final verify = find.byKey(const Key('inventory-ocr-verified'));
    final submit = find.byKey(const Key('inventory-ocr-validate'));
    expect(tester.widget<FilledButton>(submit).onPressed, null);
    await tester.enterText(
      find.byKey(const Key('inventory-ocr-asof')),
      '2026-11-17T09:00:00+09:00',
    );
    await tester.ensureVisible(verify);
    await tester.tap(verify);
    await tester.pump();
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    await tester.ensureVisible(find.byKey(const Key('inventory-ocr-quantity-0')));
    await tester.enterText(find.byKey(const Key('inventory-ocr-quantity-0')), '9');
    await tester.pump();
    expect(tester.widget<FilledButton>(submit).onPressed, null);
    expect(submissions, 0);
    await tester.ensureVisible(verify);
    await tester.tap(verify);
    await tester.pump();
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(submissions, 1);
    expect(submitted?.single.quantity, '9');
    expect(find.text('서버 코드 불일치'), findsOneWidget);
  });
  testWidgets('empty OCR allows manual correction on a narrow screen with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(320, 1000), textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: InventoryOcrEditor(
              initialRows: const [],
              onValidate: (_, _) async => false,
              error: () => null,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('자동 분리한 품목 0개'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('inventory-ocr-code-0')),
      300,
      scrollable: find
          .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
          .first,
    );
    expect(find.byKey(const Key('inventory-ocr-code-0')), findsOneWidget);
    expect(tester.takeException(), null);
  });
  testWidgets('local original preview supports zoom and leaves image cache when dismissed', (
    tester,
  ) async {
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    final provider = MemoryImage(bytes);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InventoryOcrEditor(
            initialRows: const [],
            previewBytes: bytes,
            onValidate: (_, _) async => false,
            error: () => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('inventory-ocr-local-preview')), findsOneWidget);
    expect(tester.widget<InteractiveViewer>(find.byType(InteractiveViewer)).maxScale, 5);
    await tester.runAsync(
      () => precacheImage(provider, tester.element(find.byType(InventoryOcrEditor))),
    );
    expect(PaintingBinding.instance.imageCache.containsKey(provider), true);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(PaintingBinding.instance.imageCache.containsKey(provider), false);
  });
}
