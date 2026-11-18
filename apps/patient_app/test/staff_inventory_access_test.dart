import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/pharmacy_inventory_repository.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';

import 'staff_account_test.dart' show FakeStaff;
import 'ui/features/pharmacy/pharmacy_inventory_test.dart' show FakeInventory;

class ScopedInventory extends FakeInventory {
  ScopedInventory(this.scoped);
  final bool scoped;
  @override
  Future<List<InventoryPharmacy>> pharmacies() async =>
      scoped ? [const InventoryPharmacy('clinic', '승인된 소속 약국')] : [];
}

class InventoryStaff extends FakeStaff implements PharmacyInventoryProvider {
  InventoryStaff(this.inventory);
  @override
  final PharmacyInventoryRepository inventory;
}

void main() {
  for (final scoped in [false, true]) {
    testWidgets('inventory entry requires explicit pharmacy scope: $scoped', (tester) async {
      final repo = InventoryStaff(ScopedInventory(scoped))..approved = true;
      await tester.pumpWidget(
        MaterialApp(
          home: StaffWorkspaceScreen(
            repository: repo,
            onSignOut: () async {},
            onPatientMode: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('staff-inventory-open')), scoped ? findsOneWidget : findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }
  testWidgets('unapproved user cannot enter inventory even if a scope result is supplied', (
    tester,
  ) async {
    final repo = InventoryStaff(ScopedInventory(true));
    await tester.pumpWidget(
      MaterialApp(
        home: StaffWorkspaceScreen(repository: repo, onSignOut: () async {}, onPatientMode: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('staff-inventory-open')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
