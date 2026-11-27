import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/pharmacy_inventory_repository.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/pharmacy_inventory_screen.dart';
import 'package:yakri_patient/ui/features/pharmacy/view_models/pharmacy_inventory_view_model.dart';

class FakeInventory implements PharmacyInventoryRepository {
  int commits = 0;
  bool valid = true, alreadyApplied = false;
  Completer<InventoryPage>? pending;
  Completer<InventoryPreview?>? picked;
  final item = InventoryItem(
    code: '001',
    name: '이지엔6애니연질캡슐(이부프로펜)_(0.2g/1캡슐)',
    quantity: 30,
    unit: '정',
    asOf: DateTime.utc(2026, 11, 17),
    source: 'csv',
  );
  @override
  Future<List<InventoryPharmacy>> pharmacies() async => [const InventoryPharmacy('p', '시험 약국')];
  @override
  Future<InventoryPage> list(String id, {String search = '', int offset = 0}) =>
      pending?.future ??
      Future.value(InventoryPage(commits == 0 ? [] : [item], commits == 0 ? 0 : 1));
  @override
  Future<InventoryPreview?> pickCsv(String id) async => picked != null
      ? await picked!.future
      : InventoryPreview(
          batchId: valid ? 'batch' : null,
          rows: [item],
          errors: valid ? [] : ['제품명 불일치'],
          source: 'csv',
        );
  @override
  Future<InventoryPreview> prepareCsv(String id, List<int> bytes) async => (await pickCsv(id))!;
  @override
  Future<InventoryPreview> fetchMysqlDemo(String id) async => (await pickCsv(id))!;
  @override
  Future<InventoryCommitResult> commit(String id) async {
    commits++;
    return InventoryCommitResult(1, alreadyApplied: alreadyApplied);
  }
}

void main() {
  testWidgets('inventory name places package strength on a separate line', (tester) async {
    final repo = FakeInventory()..commits = 1;
    await tester.pumpWidget(MaterialApp(home: PharmacyInventoryScreen(repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('이지엔6애니연질캡슐(이부프로펜)\n(0.2g/1캡슐)'), findsOneWidget);
    expect(find.text('30 정'), findsOneWidget);
    expect(repo.item.name, '이지엔6애니연질캡슐(이부프로펜)_(0.2g/1캡슐)');
  });
  testWidgets('preview does not write; only explicit confirm commits', (tester) async {
    final repo = FakeInventory();
    await tester.pumpWidget(MaterialApp(home: PharmacyInventoryScreen(repository: repo)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('inventory-mysql')), findsNothing);
    await tester.tap(find.byKey(const Key('inventory-csv')));
    await tester.pumpAndSettle();
    expect(repo.commits, 0);
    final confirm = find.byKey(const Key('inventory-commit'));
    await tester.ensureVisible(confirm);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(repo.commits, 1);
    expect(find.text('반영 전 확인'), findsNothing);
  });
  testWidgets('invalid preview cannot be confirmed', (tester) async {
    final repo = FakeInventory()..valid = false;
    await tester.pumpWidget(MaterialApp(home: PharmacyInventoryScreen(repository: repo)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('inventory-csv')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('inventory-commit'))).onPressed,
      isNull,
    );
    expect(repo.commits, 0);
  });
  test('idempotent server response is shown as an already-applied result', () async {
    final repo = FakeInventory()..alreadyApplied = true;
    final vm = PharmacyInventoryViewModel(repo);
    await vm.loadPharmacies();
    await vm.prepare();
    await vm.commit();
    expect(vm.notice, contains('이미 반영된 자료'));
    vm.dispose();
  });
  testWidgets('stock import fits narrow screens and enlarged text in both themes', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: MediaQuery(
            data: const MediaQueryData(size: Size(320, 900), textScaler: TextScaler.linear(2)),
            child: PharmacyInventoryScreen(key: ValueKey(brightness), repository: FakeInventory()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
  test('document picker pause does not discard the returned preview', () async {
    final repo = FakeInventory();
    final vm = PharmacyInventoryViewModel(repo);
    await vm.loadPharmacies();
    repo.picked = Completer<InventoryPreview?>();
    final request = vm.prepare();
    vm.hide();
    vm.show();
    repo.picked!.complete(
      InventoryPreview(batchId: 'batch', rows: [repo.item], errors: [], source: 'csv'),
    );
    await request;
    expect(vm.preview?.canCommit, true);
    expect(repo.commits, 0);
    vm.dispose();
  });
  test('late results after hiding or disposal cannot restore inventory', () async {
    final repo = FakeInventory(), model = PharmacyInventoryViewModel(FakeInventory());
    model.dispose();
    final vm = PharmacyInventoryViewModel(repo);
    await vm.loadPharmacies();
    repo.pending = Completer<InventoryPage>();
    final request = vm.load();
    vm.hide();
    repo.pending!.complete(InventoryPage([repo.item], 1));
    await request;
    expect(vm.rows, isEmpty);
    vm.dispose();
  });
}
