import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/saved_medicine_repository.dart';
import 'package:yakri_patient/domain/models/saved_medicine.dart';
import 'package:yakri_patient/ui/features/medications/views/saved_medicines_screen.dart';

class _FakeSavedMedicineRepository implements SavedMedicineRepository {
  _FakeSavedMedicineRepository([this.items = const []]);

  List<SavedMedicine> items;

  @override
  Future<List<SavedMedicine>> fetchAll() async => items;

  @override
  Future<void> saveAll(List<SavedMedicine> medicines) async {
    items = List.of(medicines);
  }
}

void main() {
  testWidgets('빈 복용약 화면에서 약을 추가하고 기기 저장소에 반영한다', (tester) async {
    final repository = _FakeSavedMedicineRepository();
    await tester.pumpWidget(
      MaterialApp(home: SavedMedicinesScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('아직 등록한 약이 없어요'), findsOneWidget);
    await tester.tap(find.byKey(const Key('add-saved-medicine-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('saved-medicine-name-field')),
      '마루혈압정',
    );
    final save = find.byKey(const Key('save-medicine-button'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(find.text('마루혈압정'), findsOneWidget);
    expect(repository.items.single.displayName, '마루혈압정');
    expect(find.textContaining('이 기기에만 저장'), findsOneWidget);
  });

  testWidgets('320px와 큰 글자에서도 목록과 추가 버튼에 접근할 수 있다', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _FakeSavedMedicineRepository([
      const SavedMedicine(id: '1', displayName: '마루혈압정', strength: '5mg', dosageForm: '정제'),
    ]);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(home: SavedMedicinesScreen(repository: repository)),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('마루혈압정'), findsOneWidget);
    expect(find.byKey(const Key('add-saved-medicine-button')), findsOneWidget);
  });
}
