import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/inventory_ocr_repository.dart';
import 'package:yakri_patient/data/services/inventory_csv_parser.dart';
import 'package:yakri_patient/domain/models/inventory_ocr_draft.dart';
import 'package:yakri_patient/ui/features/pharmacy/view_models/pharmacy_inventory_view_model.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/pharmacy_inventory_screen.dart';

import 'pharmacy_inventory_test.dart' show FakeInventory;

import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';

class FakeOcr implements InventoryOcrRepository {
  Completer<InventoryOcrDraft?>? pending;
  bool cameraUsed = false;
  @override
  Future<InventoryOcrDraft?> recognize({bool camera = false}) async {
    cameraUsed = camera;
    return pending?.future ??
        const InventoryOcrDraft(
          rows: [
            InventoryOcrDraftRow(code: '123456', name: '시험약', quantity: '12', unit: '정'),
          ],
        );
  }
}

class RecordingInventory extends FakeInventory {
  List<Map<String, String>>? prepared;
  @override
  Future<InventoryPreview> prepareCsv(String id, List<int> bytes) {
    prepared = parseInventoryCsv(bytes);
    return super.prepareCsv(id, bytes);
  }
}

class MultipleInventory extends RecordingInventory {
  @override
  Future<List<InventoryPharmacy>> pharmacies() async => const [
    InventoryPharmacy('p', '처음 약국'),
    InventoryPharmacy('other', '다른 약국'),
  ];
}

void main() {
  test(
    'OCR recognition does not call inventory prepare or commit; only reviewed fields prepare',
    () async {
      final repository = RecordingInventory(), ocr = FakeOcr();
      final model = PharmacyInventoryViewModel(repository, ocr: ocr);
      await model.loadPharmacies();
      final draft = await model.recognizeStock(camera: true);
      expect(ocr.cameraUsed, true);
      expect(repository.prepared, null);
      expect(repository.commits, 0);
      expect(await model.prepareOcrDraft(draft!.rows, '', expectedPharmacyId: 'p'), false);
      expect(repository.prepared, null);
      expect(
        await model.prepareOcrDraft(
          draft.rows,
          '2026-11-17T09:00:00+09:00',
          expectedPharmacyId: 'p',
        ),
        true,
      );
      expect(repository.prepared?.single['quantity'], '12');
      expect(model.preview?.canCommit, true);
      expect(repository.commits, 0);
      await model.commit();
      expect(repository.commits, 1);
      model.dispose();
    },
  );
  test('a draft captured for a previous pharmacy cannot prepare against a new scope', () async {
    final repository = MultipleInventory();
    final model = PharmacyInventoryViewModel(repository, ocr: FakeOcr());
    await model.loadPharmacies();
    final draft = await model.recognizeStock();
    await model.choose('other');
    expect(
      await model.prepareOcrDraft(
        draft!.rows,
        '2026-11-17T09:00:00+09:00',
        expectedPharmacyId: 'p',
      ),
      false,
    );
    expect(repository.prepared, null);
    expect(repository.commits, 0);
    expect(model.preview, null);
    expect(model.error, contains('선택한 약국이 바뀌었어요'));
    model.dispose();
  });
  test('picker pause/resume keeps result; result after disposal cannot reappear', () async {
    final repository = RecordingInventory(), ocr = FakeOcr()..pending = Completer();
    final model = PharmacyInventoryViewModel(repository, ocr: ocr);
    await model.loadPharmacies();
    final pending = model.recognizeStock();
    model.hide();
    model.show();
    ocr.pending!.complete(const InventoryOcrDraft(rows: []));
    expect((await pending)?.rows, isEmpty);
    expect(repository.prepared, null);
    ocr.pending = Completer();
    final discarded = model.recognizeStock();
    model.dispose();
    ocr.pending!.complete(const InventoryOcrDraft(rows: []));
    expect(await discarded, null);
  });
  testWidgets('gallery OCR opens editable draft and cancel creates no inventory preview', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = RecordingInventory();
    await tester.pumpWidget(
      MaterialApp(
        home: PharmacyInventoryScreen(repository: repository, ocr: FakeOcr()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('inventory-ocr-gallery')));
    await tester.pumpAndSettle();
    expect(find.text('인식한 재고표 확인·수정'), findsOneWidget);
    expect(repository.prepared, null);
    expect(repository.commits, 0);
    await tester.scrollUntilVisible(
      find.text('초안 취소'),
      400,
      scrollable: find
          .descendant(of: find.byType(BottomSheet), matching: find.byType(Scrollable))
          .first,
    );
    await tester.tap(find.text('초안 취소'));
    await tester.pumpAndSettle();
    expect(find.text('반영 전 확인'), findsNothing);
    expect(repository.prepared, null);
  });
}
