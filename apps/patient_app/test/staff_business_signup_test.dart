import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/ui/features/auth/views/auth_screen.dart';
import 'package:yakri_patient/ui/features/pharmacy/widgets/staff_business_verification.dart';

import 'support/fakes.dart';
import 'staff_account_test.dart' show FakeStaff;

class Verifier extends FakeStaff implements StaffBusinessVerifier {
  int lookups = 0;
  bool mismatch = false;
  Completer<DateTime>? pending;
  @override
  Future<DateTime> verifyBusiness({
    required String email,
    required String pharmacyName,
    required String address,
    required String businessNumber,
    required String representativeName,
    required String openedOn,
    required bool consent,
  }) async {
    lookups++;
    if (mismatch) throw const InquiryRepositoryException('국세청 정보 불일치');
    return pending != null ? pending!.future : DateTime.now().add(const Duration(hours: 1));
  }
}

class StaffAuth extends FakeAuthRepository implements StaffAccountProvider {
  StaffAuth(this.staffAccounts);
  @override
  final Verifier staffAccounts;
}

Future<void> fillBusiness(WidgetTester tester) async {
  for (final field in {
    'staff-business-name': '테스트 약국',
    'staff-business-address': '테스트 주소',
    'staff-business-number': '1234567890',
    'staff-business-representative': '테스트 대표',
    'staff-business-opened': '20000101',
  }.entries) {
    await tester.enterText(find.byKey(ValueKey(field.key)), field.value);
  }
  await tester.tap(
    find.descendant(
      of: find.byKey(const Key('staff-business-consent')),
      matching: find.byType(Checkbox),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('Pharmacy signup stays locked until official lookup; email changes invalidate it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final verifier = Verifier();
    final auth = StaffAuth(verifier);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          repository: auth,
          agreementRepository: FakeAgreementRepository(),
          onAuthenticated: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('auth-mode-link')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('약국 담당자'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('auth-email-field')), 'staff@example.com');
    await tester.pumpAndSettle();
    final submit = find.byKey(const Key('auth-submit-button'));
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await fillBusiness(tester);
    verifier.mismatch = true;
    await tester.tap(find.byKey(const Key('verify-staff-business-button')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(auth.signUpCount, 0);
    verifier.mismatch = false;
    await tester.tap(find.byKey(const Key('verify-staff-business-button')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    expect(verifier.approved, isFalse);
    await tester.enterText(find.byKey(const Key('auth-email-field')), 'other@example.com');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(auth.signUpCount, 0);
    await tester.tap(find.byKey(const Key('verify-staff-business-button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('auth-password-field')), 'test-password');
    await tester.enterText(
      find.byKey(const Key('auth-password-confirmation-field')),
      'test-password',
    );
    for (final key in ['service-terms-checkbox', 'privacy-policy-checkbox']) {
      await tester.tap(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Checkbox)));
    }
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(auth.signUpCount, 1);
    expect(verifier.intent, isTrue);
    expect(verifier.approved, isFalse);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('A late business response cannot validate a changed email', (tester) async {
    final verifier = Verifier()..pending = Completer<DateTime>();
    DateTime? expires;
    Future<void> mount(String email) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StaffBusinessVerification(
              repository: verifier,
              email: email,
              onChanged: (value, _, _, _) => expires = value,
            ),
          ),
        ),
      ),
    );
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await mount('staff@example.com');
    await tester.pumpAndSettle();
    await fillBusiness(tester);
    await tester.tap(find.byKey(const Key('verify-staff-business-button')));
    await tester.pump();
    await mount('other@example.com');
    await tester.pump();
    verifier.pending!.complete(DateTime.now().add(const Duration(hours: 1)));
    await tester.pumpAndSettle();
    expect(expires, isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Missing lookup configuration cannot return a verification', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StaffBusinessVerification(
              repository: null,
              email: 'staff@example.com',
              onChanged: (_, _, _, _) => fail('no verifier may not succeed'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('verify-staff-business-button')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('verify-staff-business-button')))
          .onPressed,
      isNull,
    );
    await tester.pumpWidget(const SizedBox());
  });
}
