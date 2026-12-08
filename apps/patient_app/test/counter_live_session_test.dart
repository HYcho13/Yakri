import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/pharmacy_inventory_repository.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inventory.dart';

import '../tool/counter_showcase/counter_live_session.dart';
import '../tool/counter_showcase/counter_shadow_repository.dart';
import 'staff_account_test.dart' show FakeStaff;
import 'support/fakes.dart';
import 'ui/features/pharmacy/pharmacy_inventory_test.dart' show FakeInventory;

class _CounterInventory extends FakeInventory {
  bool canReadInquiryPharmacy = false;

  @override
  Future<List<InventoryPharmacy>> pharmacies() async => [
    ...await super.pharmacies(),
    if (canReadInquiryPharmacy) const InventoryPharmacy('clinic', '시험 약국'),
  ];

  @override
  Future<InventoryPage> list(String id, {String search = '', int offset = 0}) async =>
      InventoryPage([item], 1);
}

class _CounterStaff extends FakeStaff implements PharmacyInventoryProvider {
  @override
  final _CounterInventory inventory = _CounterInventory();
  String phase = 'queued';

  @override
  Future<List<StaffInquiry>> inquiries(String pharmacyId) async => [
    StaffInquiry(
      record: DemoInquiry(
        id: 'inquiry',
        pharmacyName: '모의 약국',
        status: phase,
        expiresAt: DateTime(2099),
      ),
      medicineNames: [inventory.item.name, '가상 품목 B'],
      medicineCodes: [inventory.item.code, inventory.item.code],
    ),
  ];

  @override
  Future<void> receive(String inquiryId) async {
    phase = 'received';
  }

  @override
  Future<void> respond(String inquiryId, List<String> statuses) async {
    await super.respond(inquiryId, statuses);
    phase = 'responded';
  }
}

class _Shadow implements CounterShadowRepository {
  bool enabled = false;
  int evaluations = 0;

  @override
  Future<Map<String, Object?>> status(String pharmacyId, {bool? enabled}) async {
    if (enabled != null) this.enabled = enabled;
    return {'enabled': this.enabled, 'trials': evaluations};
  }

  @override
  Future<Map<String, Object?>> evaluate(
    String pharmacyId,
    String inquiryId,
    List<int> positions,
    int threshold,
  ) async {
    evaluations++;
    return {'outcome': 'stale'};
  }
}

void main() {
  late FakeAuthRepository auth;
  late _CounterStaff staff;
  late CounterLiveSession session;
  late _Shadow shadow;

  setUp(() {
    auth = FakeAuthRepository(signedIn: true);
    staff = _CounterStaff()..approved = true;
    shadow = _Shadow();
    session = CounterLiveSession(auth, staff, auth.currentUser!.id, auth.signOut, shadow: shadow);
  });
  tearDown(() => auth.dispose());

  test('scope, explicit reception and response are enforced by the terminal bridge', () async {
    final scopes = await session.handle({'action': 'scopes'});
    expect((scopes['inquiries'] as List).single['id'], 'clinic');
    expect((scopes['inventory'] as List).single['id'], 'p');
    expect(await session.handle({'action': 'inquiries', 'pharmacy': 'p'}), contains('error'));
    final response = {
      'action': 'respond',
      'pharmacy': 'clinic',
      'id': 'inquiry',
      'statuses': ['available', 'checking'],
    };
    expect(await session.handle(response), contains('error'));
    expect(staff.sent, isNull);
    expect(
      await session.handle({'action': 'receive', 'pharmacy': 'clinic', 'id': 'inquiry'}),
      isEmpty,
    );
    expect(
      await session.handle({
        ...response,
        'statuses': ['available'],
      }),
      contains('error'),
    );
    expect(await session.handle(response), isEmpty);
    expect(staff.sent, ['available', 'checking']);
    expect(await session.handle(response), contains('error'));
  });

  test('reference stock requires inventory scope and exact product identity', () async {
    final request = {'action': 'referenceStock', 'pharmacy': 'clinic', 'id': 'inquiry'};
    expect((await session.handle(request))['allowed'], isFalse);
    staff.inventory.canReadInquiryPharmacy = true;
    final rows = (await session.handle(request))['rows'] as List<Object?>;
    expect(rows.first, containsPair('code', staff.inventory.item.code));
    expect(rows.last, isNull);
    staff.approved = false;
    expect(await session.handle(request), containsPair('accessChanged', true));
  });

  test('trial reuses scoped reads and never sends or acknowledges an inquiry', () async {
    final setting = {'action': 'setShadow', 'pharmacy': 'clinic', 'enabled': true};
    expect(await session.handle(setting), containsPair('available', false));
    expect(shadow.enabled, isFalse);
    staff.inventory.canReadInquiryPharmacy = true;
    expect(await session.handle(setting), containsPair('enabled', true));
    final reply = await session.handle({
      'action': 'trialStock',
      'pharmacy': 'clinic',
      'id': 'inquiry',
      'threshold': 1,
      'positions': [0, 1],
    });
    expect(reply['outcome'], 'stale');
    expect(shadow.evaluations, 1);
    expect(staff.sent, isNull);
    expect(staff.phase, 'queued');
    expect(staff.inventory.commits, 0);
  });

  test('CSV writes require an authorized preview and an active user', () async {
    final commit = {'action': 'commit', 'pharmacy': 'p', 'confirmed': true};
    final preview = {'action': 'preview', 'pharmacy': 'p'};

    expect(await session.handle(commit), contains('error'));
    staff.inventory.valid = false;
    expect((await session.handle(preview))['canCommit'], isFalse);
    expect(await session.handle(commit), contains('error'));
    staff.inventory.valid = true;
    expect((await session.handle(preview))['canCommit'], isTrue);
    expect(await session.handle({...commit, 'pharmacy': 'clinic'}), contains('error'));
    expect(await session.handle({...commit, 'confirmed': false}), contains('error'));
    expect(staff.inventory.commits, 0);
    expect(await session.handle(commit), contains('message'));
    expect(await session.handle(commit), contains('error'));
    expect(staff.inventory.commits, 1);
    await session.handle(preview);
    await auth.signOut();
    expect(await session.handle(commit), contains('error'));
    expect(staff.inventory.commits, 1);
  });
}
