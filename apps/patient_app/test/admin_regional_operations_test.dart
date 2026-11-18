import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/operations_repository.dart';
import 'package:yakri_patient/domain/models/admin_operations.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_route.dart';
import 'package:yakri_patient/ui/features/admin/views/admin_operations_screen.dart';
import 'package:yakri_patient/ui/features/admin/view_models/operations_list_view_model.dart';

import 'admin_operations_test.dart' show FakeOperations;

class RegionalFake extends FakeOperations implements RegionalOperationsRepository {
  final calls = <Map<String, Object?>>[];
  Completer<AdminOperationPage>? pending;
  @override
  Future<List<AdminOperationRegion>> regions() async => const [
    AdminOperationRegion(
      province: '서울',
      district: '종로구',
      pharmacyCount: 65,
      participatingCount: 2,
      waitingCount: 3,
    ),
    AdminOperationRegion(
      province: '경기',
      district: '수원시 영통구',
      pharmacyCount: 3,
      participatingCount: 1,
      waitingCount: 1,
    ),
  ];
  @override
  Future<AdminOperationPage> regionalList(
    AdminModule kind, {
    String province = '',
    String district = '',
    String pharmacyId = '',
    String status = '',
    String search = '',
    int offset = 0,
  }) async {
    calls.add({
      'kind': kind,
      'province': province,
      'district': district,
      'pharmacyId': pharmacyId,
      'status': status,
      'offset': offset,
    });
    if (pending != null) return pending!.future;
    final item = OperationItem.fromMap(
      kind,
      kind == AdminModule.pharmacies
          ? {
              'id': 'ph-$offset',
              'name': '지역 테스트 약국',
              'address': '서울특별시 종로구 테스트로',
              'province': province,
              'district': district,
              'is_participating': false,
              'data_source': 'qa',
              'is_paused': false,
            }
          : {
              'id': 'q-$offset',
              'pharmacy_id': pharmacyId,
              'pharmacy_name': '지역 테스트 약국',
              'status': 'received',
              'medicine_count': 2,
              'province': province,
              'district': district,
            },
    );
    return AdminOperationPage(rows: [item], total: 120, offset: offset);
  }
}

Finder dropdown(String label) => find.byKey(
  ValueKey(
    'admin-select-${label == '시·도'
        ? 'province'
        : label == '시·군·구'
        ? 'district'
        : 'status'}',
  ),
);
void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;
  testWidgets('province district status and page are passed to server query', (tester) async {
    final repo = RegionalFake();
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: AdminOperationsScreen(repository: repo, kind: AdminModule.pharmacies),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(dropdown('시·도'));
    await tester.pumpAndSettle();
    await tester.tap(dropdown('시·도'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('서울').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(dropdown('시·군·구'));
    await tester.pumpAndSettle();
    await tester.tap(dropdown('시·군·구'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('종로구').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(dropdown('상태'));
    await tester.pumpAndSettle();
    await tester.tap(dropdown('상태'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('운영 제한').last);
    await tester.pumpAndSettle();
    expect(repo.calls.last['province'], '서울');
    expect(repo.calls.last['district'], '종로구');
    expect(repo.calls.last['status'], 'paused');
    await tester.scrollUntilVisible(
      find.text('다음 페이지'),
      200,
      scrollable: find
          .descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable))
          .first,
    );
    await Scrollable.ensureVisible(tester.element(find.text('다음 페이지')), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.text('다음 페이지'));
    await tester.pumpAndSettle();
    expect(repo.calls.last['offset'], 50);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('all region menus accept taps after real YakriRoute push', (tester) async {
    final repo = RegionalFake();
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                YakriRoute<void>(
                  builder: (_) =>
                      AdminOperationsScreen(repository: repo, kind: AdminModule.inquiries),
                ),
              ),
              child: const Text('관리 열기'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('관리 열기'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(dropdown('시·도'));
    await tester.pumpAndSettle();
    await tester.tap(dropdown('시·도'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('서울').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(dropdown('시·군·구'));
    await tester.pumpAndSettle();
    await tester.tap(dropdown('시·군·구'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('종로구').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(dropdown('상태'));
    await tester.pumpAndSettle();
    await tester.tap(dropdown('상태'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('응답 완료').last);
    await tester.pumpAndSettle();
    expect(repo.calls.last['province'], '서울');
    expect(repo.calls.last['district'], '종로구');
    expect(repo.calls.last['status'], 'responded');
  });
  testWidgets('regional pharmacy opens only that pharmacy inquiry list', (tester) async {
    final repo = RegionalFake();
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: AdminOperationsScreen(
          repository: repo,
          kind: AdminModule.pharmacies,
          initialProvince: '서울',
          initialDistrict: '종로구',
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = find.byKey(const ValueKey('admin-pharmacy-inquiries-ph-0'));
    await tester.scrollUntilVisible(
      button,
      200,
      scrollable: find
          .descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable))
          .first,
    );
    await Scrollable.ensureVisible(tester.element(button), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(repo.calls.last['kind'], AdminModule.inquiries);
    expect(repo.calls.last['pharmacyId'], 'ph-0');
    expect(repo.calls.last['province'], '서울');
    expect(repo.calls.last['district'], '종로구');
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('region controls fit 320px with doubled text in light and dark', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final theme in [YakriTheme.light, YakriTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: AdminOperationsScreen(repository: RegionalFake(), kind: AdminModule.inquiries),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(dropdown('상태'));
      await tester.pumpAndSettle();
      await tester.tap(dropdown('상태'));
      await tester.pumpAndSettle();
      expect(find.text('문의·운영 상태'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await Scrollable.ensureVisible(tester.element(find.text('응답 완료').last), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(find.text('응답 완료').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('문의·운영 상태'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });
  test('late region response cannot overwrite newer selection', () async {
    final repo = RegionalFake();
    final pending = Completer<AdminOperationPage>();
    repo.pending = pending;
    final model = OperationsListViewModel(repo, kind: AdminModule.pharmacies);
    final first = model.load(province: '서울');
    repo.pending = null;
    await model.load(province: '경기');
    pending.complete(const AdminOperationPage(rows: [], total: 999));
    await first;
    expect(model.rows, isNotEmpty);
    expect(model.total, 120);
    model.dispose();
  });
}
