import 'package:yakri_patient/l10n/app_localizations.dart';

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/data/repositories/pharmacy_inventory_repository.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';
import 'package:yakri_patient/ui/features/pharmacy/widgets/staff_inquiry_card.dart';

import 'staff_account_test.dart' show FakeStaff;
import 'ui/features/pharmacy/pharmacy_inventory_test.dart' show FakeInventory;

class OfflineStaff extends FakeStaff {
  @override
  Future<StaffAccountContext> accountContext() async => throw Exception('offline');
}

class TwoMedicineStaff extends FakeStaff {
  TwoMedicineStaff() {
    approved = true;
  }
  final row = StaffInquiry(
    record: DemoInquiry(
      id: 'tablet-inquiry',
      pharmacyName: '테스트 약국',
      status: 'queued',
      expiresAt: DateTime(2099),
    ),
    medicineNames: const ['첫번째 긴 공식 약품명(성분명)_(0.5g/1정)', '두번째 약품명'],
  );
  @override
  Future<List<StaffInquiry>> inquiries(String pharmacyId) async =>
      pendingInquiries != null ? pendingInquiries!.future : [row];
}

class MultipleInquiryStaff extends TwoMedicineStaff {
  late final second = StaffInquiry(
    record: DemoInquiry(
      id: 'second-inquiry',
      pharmacyName: '테스트 약국',
      status: 'queued',
      expiresAt: DateTime(2099, 2),
    ),
    medicineNames: const ['다른 약품'],
  );

  @override
  Future<List<StaffInquiry>> inquiries(String pharmacyId) async =>
      pendingInquiries != null ? pendingInquiries!.future : [row, second];
}

class DelayedInventory extends FakeInventory {
  final first = Completer<List<InventoryPharmacy>>();
  int scopeReads = 0;
  @override
  Future<List<InventoryPharmacy>> pharmacies() =>
      ++scopeReads == 1 ? first.future : Future.value([const InventoryPharmacy('clinic', '승인 소속')]);
}

class TwoPharmacyInventoryStaff extends TwoMedicineStaff implements PharmacyInventoryProvider {
  TwoPharmacyInventoryStaff(this.inventory);
  @override
  final DelayedInventory inventory;
  @override
  Future<List<StaffPharmacy>> pharmacies() async => [
    const StaffPharmacy(id: 'clinic', name: '첫 약국', pendingCount: 1),
    const StaffPharmacy(id: 'other', name: '두번째 약국', pendingCount: 0),
  ];
}

Future<void> mountTablet(
  WidgetTester tester,
  TwoMedicineStaff repo, {
  Size size = const Size(1180, 900),
  ThemeData? theme,
  double scale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? YakriTheme.light,
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
        child: StaffWorkspaceScreen(repository: repo, onSignOut: () async {}, onPatientMode: () {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder queueScroll(bool split) => find
    .descendant(
      of: find.byKey(
        PageStorageKey(split ? 'staff-inquiry-queue-wide' : 'staff-inquiry-queue-compact'),
      ),
      matching: find.byType(Scrollable),
    )
    .first;
Future<void> reach(WidgetTester tester, Finder target, {bool split = true}) async {
  final scrollable = split
      ? find
            .descendant(
              of: find.byKey(const PageStorageKey('staff-inquiry-detail')),
              matching: find.byType(Scrollable),
            )
            .first
      : queueScroll(false);
  await tester.scrollUntilVisible(target, 140, scrollable: scrollable);
  await Scrollable.ensureVisible(tester.element(target), alignment: .5);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
}

void main() {
  testWidgets('connection failure remains distinct from approval failure in English', (
    tester,
  ) async {
    final repo = OfflineStaff();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StaffWorkspaceScreen(repository: repo, onSignOut: () async {}, onPatientMode: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not connect to the inbox'), findsOneWidget);
    expect(find.text('Staff access is required'), findsNothing);
  });
  testWidgets('staff inbox and response choices use English and fit larger text', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.physicalSize = const Size(1180, 900);
    tester.view.devicePixelRatio = 1;
    final repo = TwoMedicineStaff();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StaffWorkspaceScreen(repository: repo, onSignOut: () async {}, onPatientMode: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pharmacy inbox'), findsOneWidget);
    expect(find.text('Needs response'), findsWidgets);
    expect(find.text('In stock'), findsWidgets);
    expect(find.text('Send response to user'), findsOneWidget);
    tester.view.physicalSize = const Size(320, 720);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: StaffWorkspaceScreen(repository: repo, onSignOut: () async {}, onPatientMode: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('terminal filters expired requests in the landscape layout', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = TwoMedicineStaff();
    repo.pendingInquiries = Completer<List<StaffInquiry>>()
      ..complete([
        repo.row,
        StaffInquiry(
          record: DemoInquiry(
            id: 'expired-request',
            pharmacyName: '테스트 약국',
            status: 'queued',
            expiresAt: DateTime(2020),
          ),
          medicineNames: const ['만료된 약품'],
        ),
      ]);
    await mountTablet(tester, repo, size: const Size(940, 850));
    expect(find.byKey(const Key('staff-workspace-split')), findsOneWidget);
    expect(find.textContaining('만료된 약품'), findsNothing);
    final expired = find.byKey(const ValueKey('staff-filter-expired'));
    await tester.scrollUntilVisible(expired, 180, scrollable: queueScroll(true));
    await tester.ensureVisible(expired);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(expired.hitTestable(), 160, scrollable: queueScroll(true));
    await tester.tap(expired.hitTestable());
    await tester.pumpAndSettle();
    expect(find.textContaining('만료된 약품'), findsWidgets);
    expect(find.byKey(const ValueKey('staff-send-expired-request')), findsNothing);
  });
  testWidgets(
    'wide screen separates overview and queue and sends only explicitly completed responses',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = TwoMedicineStaff();
      await mountTablet(tester, repo);
      expect(find.byKey(const Key('staff-workspace-split')), findsOneWidget);
      final first = find.byKey(const ValueKey('staff-response-tablet-inquiry-0-available'));
      await reach(tester, first);
      expect(tester.getSize(first).height, greaterThanOrEqualTo(48));
      await tester.tap(first);
      await tester.pumpAndSettle();
      expect(tester.getSemantics(first).flagsCollection.isSelected, ui.Tristate.isTrue);
      expect(repo.sent, isNull);
      final send = find.byKey(const ValueKey('staff-send-tablet-inquiry'));
      await reach(tester, send);
      expect(tester.widget<FilledButton>(send).onPressed, isNull);
      final second = find.byKey(const ValueKey('staff-response-tablet-inquiry-1-checking'));
      await reach(tester, second);
      await tester.tap(second);
      await tester.pumpAndSettle();
      await reach(tester, send);
      expect(tester.widget<FilledButton>(send).onPressed, isNotNull);
      expect(repo.sent, isNull);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(repo.sent, ['available', 'checking']);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'tablet selection and pharmacy form remain usable during polling and after compact resize',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = TwoMedicineStaff();
      await mountTablet(tester, repo);
      final first = find.byKey(const ValueKey('staff-response-tablet-inquiry-0-available'));
      await reach(tester, first);
      await tester.tap(first);
      await tester.pumpAndSettle();
      repo.pendingInquiries = Completer<List<StaffInquiry>>();
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(
        tester
            .widget<OutlinedButton>(
              find.descendant(of: first, matching: find.byType(OutlinedButton)),
            )
            .onPressed,
        isNotNull,
      );
      expect(
        tester
            .widget<DropdownButtonFormField<String>>(find.byType(DropdownButtonFormField<String>))
            .onChanged,
        isNotNull,
      );
      expect(tester.getSemantics(first).flagsCollection.isSelected, ui.Tristate.isTrue);
      repo.pendingInquiries!.complete([repo.row]);
      await tester.pumpAndSettle();
      // Reconfigure width through the same stateful screen, preserving the draft.
      await mountTablet(tester, repo, size: const Size(390, 844));
      expect(find.byKey(const Key('staff-workspace-split')), findsNothing);
      await reach(tester, first, split: false);
      expect(tester.getSemantics(first).flagsCollection.isSelected, ui.Tristate.isTrue);
      expect(repo.sent, isNull);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('selected inquiry and draft survive an in-flight refresh', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = MultipleInquiryStaff();
    await mountTablet(tester, repo);
    final item = find.byKey(const ValueKey('staff-list-second-inquiry'));
    await tester.scrollUntilVisible(item, 200, scrollable: queueScroll(true));
    await Scrollable.ensureVisible(tester.element(item), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(item);
    await tester.pumpAndSettle();
    final choice = find.byKey(const ValueKey('staff-response-second-inquiry-0-available'));
    await reach(tester, choice);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    repo.pendingInquiries = Completer<List<StaffInquiry>>();
    await tester.pump(const Duration(seconds: 5));
    expect(find.byKey(const ValueKey('staff-send-second-inquiry')), findsOneWidget);
    expect(tester.getSemantics(choice).flagsCollection.isSelected, ui.Tristate.isTrue);
    repo.pendingInquiries!.complete([repo.row, repo.second]);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('staff-send-second-inquiry')), findsOneWidget);
    expect(tester.getSemantics(choice).flagsCollection.isSelected, ui.Tristate.isTrue);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('320px doubled text and wide screen enlarged text fit both themes', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final theme in [YakriTheme.light, YakriTheme.dark]) {
      for (final size in [const Size(320, 700), const Size(1180, 900)]) {
        final repo = TwoMedicineStaff();
        await mountTablet(tester, repo, size: size, theme: theme, scale: 2);
        expect(find.byKey(const Key('staff-workspace-split')), findsNothing);
        final first = find.byKey(const ValueKey('staff-response-tablet-inquiry-0-available'));
        await reach(tester, first, split: false);
        await tester.tap(first);
        await tester.pumpAndSettle();
        expect(tester.getSemantics(first).flagsCollection.isSelected, ui.Tristate.isTrue);
        final second = find.byKey(const ValueKey('staff-response-tablet-inquiry-1-checking'));
        await reach(tester, second, split: false);
        await tester.tap(second);
        await tester.pumpAndSettle();
        await reach(tester, find.byKey(const ValueKey('staff-send-tablet-inquiry')), split: false);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
  testWidgets(
    'an old inventory scope request releases its guard after pharmacy selection changes',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final inventory = DelayedInventory();
      final repo = TwoPharmacyInventoryStaff(inventory);
      await mountTablet(tester, repo);
      expect(inventory.scopeReads, 1);
      tester
          .widget<DropdownButtonFormField<String>>(find.byType(DropdownButtonFormField<String>))
          .onChanged!('other');
      await tester.pumpAndSettle();
      inventory.first.complete([const InventoryPharmacy('clinic', '승인 소속')]);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('staff-inventory-open')), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(inventory.scopeReads, 2);
      expect(find.byKey(const Key('staff-inventory-open')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('new inquiry count updates after refresh and describes notification limits', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = MultipleInquiryStaff();
    await mountTablet(tester, repo);
    expect(
      tester.widget<Semantics>(find.byKey(const Key('staff-new-count'))).properties.label,
      '선택한 약국의 수신 확인 전 새 문의 2건',
    );
    expect(find.textContaining('기기 알림은 제공하지 않습니다'), findsOneWidget);
    expect(find.textContaining('관리자만 약국 운영 화면'), findsOneWidget);
    repo.pendingInquiries = Completer<List<StaffInquiry>>();
    await tester.pump(const Duration(seconds: 5));
    repo.pendingInquiries!.complete([repo.row]);
    await tester.pumpAndSettle();
    expect(
      tester.widget<Semantics>(find.byKey(const Key('staff-new-count'))).properties.label,
      '선택한 약국의 수신 확인 전 새 문의 1건',
    );
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('completed inquiry shows only a known response origin', (tester) async {
    for (final entry in <String?, String>{
      null: '응답 출처 확인 불가',
      'demo_auto': '시연용 자동응답 · 실제 약국 재고 정보가 아닙니다',
      'staff_manual': '담당자 수동 응답',
    }.entries) {
      final inquiry = StaffInquiry(
        record: DemoInquiry(
          id: 'done',
          pharmacyName: '약국',
          status: 'responded',
          expiresAt: DateTime(2099),
        ),
        medicineNames: const ['약품'],
        responseOrigin: entry.key,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StaffInquiryCard(
                inquiry: inquiry,
                drafts: const {},
                busy: false,
                onSelect: (_, _) {},
                onReceive: () {},
                onSend: () {},
              ),
            ),
          ),
        ),
      );
      expect(find.text(entry.value), findsOneWidget);
    }
  });
  testWidgets('invalid draft indexes cannot satisfy the send requirement', (tester) async {
    final row = TwoMedicineStaff().row;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StaffInquiryCard(
              inquiry: row,
              drafts: const {0: 'available', 9: 'checking'},
              busy: false,
              onSelect: (_, _) {},
              onReceive: () {},
              onSend: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('staff-send-tablet-inquiry')))
          .onPressed,
      isNull,
    );
  });
}
