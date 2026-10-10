import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_account_gate.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';
import 'package:yakri_patient/ui/features/settings/views/account_screen.dart';

import 'support/fakes.dart';

class FakeStaff implements StaffAccountRepository, StaffEvidenceUploader {
  @override
  Future<String?> pickAndUploadEvidence(String kind) async => 'mock-$kind';
  bool intent = true, approved = false, fail = false, admin = false;
  int submissions = 0, reads = 0;
  List<String>? sent;
  Completer<List<StaffInquiry>>? pendingInquiries;
  @override
  Future<void> saveStaffIntent(String email, bool staff) async {
    intent = staff;
  }

  @override
  Future<bool> staffIntent(String email) async => intent;
  @override
  Future<StaffAccountContext> accountContext() async => StaffAccountContext(
    canRespond: approved,
    canAdmin: admin,
    accountRole: admin
        ? 'admin'
        : approved
        ? 'pharmacist'
        : 'user',
    pharmacyNames: approved ? ['선택 약국'] : [],
    businessVerification: {
      'pharmacy_name': '테스트 약국',
      'address': '테스트 주소',
      'business_last4': '7890',
      'expires_at': '2099-01-01T00:00:00Z',
    },
  );
  @override
  Future<void> submitRegistration({
    required String pharmacyName,
    required String address,
    required String credentialKind,
    required String credentialNumber,
    required bool consent,
    String? applicantName,
    String? contactPhone,
    String? birthDate,
    bool birthConsent = false,
    String? licenseObject,
    String? affiliationObject,
  }) async {
    submissions++;
  }

  @override
  Future<List<StaffPharmacy>> pharmacies() async {
    reads++;
    return [const StaffPharmacy(id: 'clinic', name: '선택 약국', pendingCount: 1)];
  }

  @override
  Future<List<StaffInquiry>> inquiries(String pharmacyId) async => pendingInquiries != null
      ? pendingInquiries!.future
      : [
          StaffInquiry(
            record: DemoInquiry(
              id: 'inquiry-0001',
              pharmacyName: '선택 약국',
              status: 'queued',
              expiresAt: DateTime(2099),
            ),
            medicineNames: ['약 A'],
          ),
        ];
  @override
  Future<void> receive(String inquiryId) async {}
  @override
  Future<void> respond(String inquiryId, List<String> statuses) async {
    if (fail) throw Exception('test failure');
    sent = statuses;
  }
}

Future<void> staffReach(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 180, scrollable: find.byType(Scrollable).first);
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Administrator starts in operations and only switches patient view through settings',
    (tester) async {
      final fake = FakeStaff()..admin = true;
      await tester.pumpWidget(
        MaterialApp(
          home: StaffAccountGate(
            repository: fake,
            authRepository: FakeAuthRepository(signedIn: true),
            agreementRepository: FakeAgreementRepository(),
            child: const Text('일반 홈'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('운영자 홈'), findsOneWidget);
      expect(find.text('일반 사용자 화면으로 이동'), findsNothing);
      await tester.tap(find.byTooltip('설정'));
      await tester.pumpAndSettle();
      final toggle = find.byKey(const Key('switch-to-patient-mode'));
      await Scrollable.ensureVisible(tester.element(toggle), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.text('일반 홈'), findsOneWidget);
      expect(fake.admin, isTrue);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Signed-in administrator can reopen operations from My account without signing out', (
    tester,
  ) async {
    final fake = FakeStaff()..admin = true;
    await tester.pumpWidget(
      MaterialApp(
        home: AccountScreen(
          authRepository: FakeAuthRepository(signedIn: true),
          agreementRepository: FakeAgreementRepository(),
          staffRepository: fake,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final entry = find.byKey(const Key('account-workspace-action'));
    await tester.ensureVisible(entry);
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.text('운영자 홈'), findsOneWidget);
    expect(fake.reads, 0);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Revoked workspace entry rechecks permission and cannot reopen protected home', (
    tester,
  ) async {
    final fake = FakeStaff()..approved = true;
    await tester.pumpWidget(
      MaterialApp(
        home: AccountScreen(
          authRepository: FakeAuthRepository(signedIn: true),
          agreementRepository: FakeAgreementRepository(),
          staffRepository: fake,
        ),
      ),
    );
    await tester.pumpAndSettle();
    fake.approved = false;
    final entry = find.byKey(const Key('account-workspace-action'));
    await tester.ensureVisible(entry);
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byType(StaffWorkspaceScreen), findsNothing);
    expect(fake.reads, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Administrator enters operator home without pharmacist response privileges', (
    tester,
  ) async {
    final fake = FakeStaff()..admin = true;
    await tester.pumpWidget(
      MaterialApp(
        home: StaffAccountGate(
          repository: fake,
          authRepository: FakeAuthRepository(signedIn: true),
          child: const Text('일반 홈'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('운영자 홈'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('약국 가입 검토 열기'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('약국 가입 검토 열기'), findsOneWidget);
    expect(find.text('일반 홈'), findsNothing);
    expect(fake.reads, 0);
    expect(fake.approved, isFalse);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('My account shows server role and approved pharmacy affiliation', (tester) async {
    final fake = FakeStaff()..approved = true;
    await tester.pumpWidget(
      MaterialApp(
        home: AccountScreen(
          authRepository: FakeAuthRepository(signedIn: true),
          agreementRepository: FakeAgreementRepository(),
          staffRepository: fake,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('약사 · 승인 완료'), findsOneWidget);
    expect(find.text('소속 약국: 선택 약국'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Administrator account badge does not claim pharmacist approval', (tester) async {
    final fake = FakeStaff()..admin = true;
    await tester.pumpWidget(
      MaterialApp(
        home: AccountScreen(
          authRepository: FakeAuthRepository(signedIn: true),
          agreementRepository: FakeAgreementRepository(),
          staffRepository: fake,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('운영자 / 관리자'), findsOneWidget);
    expect(find.text('약사 · 승인 완료'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Intent cannot bypass server approval; registration requires consent', (
    tester,
  ) async {
    final fake = FakeStaff();
    await tester.pumpWidget(
      MaterialApp(
        home: StaffAccountGate(
          repository: fake,
          authRepository: FakeAuthRepository(signedIn: true),
          child: const Text('일반 홈'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('약국 담당자 등록'), findsOneWidget);
    expect(fake.reads, 0);
    final inputs = find.byType(TextField);
    await tester.enterText(inputs.at(0), '테스트 약사');
    await tester.enterText(
      find.byWidgetPredicate((w) => w is TextField && w.decoration?.labelText == '연락처'),
      '01000000000',
    );
    await tester.ensureVisible(
      find.byWidgetPredicate((w) => w is TextField && w.decoration?.labelText == '약사면허 번호'),
    );
    await tester.enterText(
      find.byWidgetPredicate((w) => w is TextField && w.decoration?.labelText == '약사면허 번호'),
      '12345678',
    );
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('담당자 확인 신청'),
      250,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    await tester.tap(find.text('담당자 확인 신청'));
    await tester.pumpAndSettle();
    expect(fake.submissions, 0);
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('담당자 확인 신청'),
      250,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    await tester.tap(find.text('담당자 확인 신청'));
    await tester.pumpAndSettle();
    expect(fake.submissions, 0);
    await tester.ensureVisible(find.text('면허 증빙 사진 첨부'));
    await tester.tap(find.text('면허 증빙 사진 첨부'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('약국 소속 자료 첨부'));
    await tester.tap(find.text('약국 소속 자료 첨부'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('담당자 확인 신청'));
    await tester.tap(find.text('담당자 확인 신청'));
    await tester.pumpAndSettle();
    expect(fake.submissions, 1);
    expect(fake.approved, isFalse);
    expect(fake.reads, 0);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Approved staff can send all item responses and failures remain visible', (
    tester,
  ) async {
    final fake = FakeStaff()..approved = true;
    await tester.pumpWidget(
      MaterialApp(
        home: StaffWorkspaceScreen(repository: fake, onSignOut: () async {}, onPatientMode: () {}),
      ),
    );
    await tester.pumpAndSettle();
    await staffReach(tester, find.text('사용자에게 응답 보내기'));
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await staffReach(tester, find.byKey(const ValueKey('staff-response-inquiry-0001-0-available')));
    await tester.tap(find.byKey(const ValueKey('staff-response-inquiry-0001-0-available')));
    await tester.pumpAndSettle();
    fake.fail = true;
    await staffReach(tester, find.text('사용자에게 응답 보내기'));
    await tester.tap(find.text('사용자에게 응답 보내기'));
    await tester.pumpAndSettle();
    expect(find.text('응답을 저장하지 못했어요. 취소·만료 상태를 확인해 주세요.'), findsOneWidget);
    fake.fail = false;
    await tester.tap(find.text('사용자에게 응답 보내기'));
    await tester.pumpAndSettle();
    expect(fake.sent, ['available']);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });
  testWidgets('Direct workspace entry without approval never reads protected inquiries', (
    tester,
  ) async {
    final fake = FakeStaff();
    await tester.pumpWidget(
      MaterialApp(
        home: StaffWorkspaceScreen(repository: fake, onSignOut: () async {}, onPatientMode: () {}),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('담당자 업무 권한이 필요해요'), findsOneWidget);
    expect(find.text('사용자에게 응답 보내기'), findsNothing);
    expect(fake.reads, 0);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Role revocation before send clears the workspace and prevents a response', (
    tester,
  ) async {
    final fake = FakeStaff()..approved = true;
    await tester.pumpWidget(
      MaterialApp(
        home: StaffWorkspaceScreen(repository: fake, onSignOut: () async {}, onPatientMode: () {}),
      ),
    );
    await tester.pumpAndSettle();
    await staffReach(tester, find.byKey(const ValueKey('staff-response-inquiry-0001-0-available')));
    await tester.tap(find.byKey(const ValueKey('staff-response-inquiry-0001-0-available')));
    await tester.pump();
    fake.approved = false;
    await staffReach(tester, find.text('사용자에게 응답 보내기'));
    await tester.tap(find.text('사용자에게 응답 보내기'));
    await tester.pumpAndSettle();
    expect(fake.sent, isNull);
    expect(find.text('담당자 업무 권한이 필요해요'), findsOneWidget);
    expect(find.text('사용자에게 응답 보내기'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('An old fetch cannot refill the screen after logout', (tester) async {
    final fake = FakeStaff()
      ..approved = true
      ..pendingInquiries = Completer();
    await tester.pumpWidget(
      MaterialApp(
        home: StaffWorkspaceScreen(
          repository: fake,
          onSignOut: () async {
            fake.approved = false;
          },
          onPatientMode: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byTooltip('업무 메뉴'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    await tester.tap(find.text('로그아웃'));
    await tester.pump();
    expect(fake.approved, isFalse);
    fake.pendingInquiries!.complete([
      StaffInquiry(
        record: DemoInquiry(
          id: 'old-query',
          pharmacyName: '이전 약국',
          status: 'queued',
          expiresAt: DateTime(2099),
        ),
        medicineNames: ['이전 약품'],
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('이전 약품'), findsNothing);
    expect(find.text('사용자에게 응답 보내기'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  test('Parses response timestamps and pharmacy medicine names', () {
    final record = DemoInquiry.fromMap({
      'id': 'a',
      'pharmacy_name': '약국',
      'status': 'responded',
      'expires_at': '2099-01-01T00:00:00Z',
      'responded_at': '2026-10-06T01:00:00Z',
      'response_expires_at': '2026-10-06T01:10:00Z',
      'response_items': [
        {'displayName': '약 A', 'status': 'checking'},
      ],
    });
    expect(record.responses.single.name, '약 A');
    expect(record.responseExpiresAt!.difference(record.respondedAt!).inMinutes, 10);
  });
}
