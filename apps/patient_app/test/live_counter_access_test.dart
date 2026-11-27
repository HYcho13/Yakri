import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';

import '../tool/counter_showcase/live_counter_access.dart';
import 'staff_account_test.dart' show FakeStaff;
import 'support/fakes.dart';

void main() {
  for (final approved in [false, true]) {
    testWidgets('staff workspace access follows server approval ($approved)', (tester) async {
      final auth = FakeAuthRepository();
      addTearDown(auth.dispose);
      final staff = FakeStaff()..approved = approved;
      await tester.pumpWidget(
        MaterialApp(
          home: LiveCounterAccess(auth: auth, staff: staff),
        ),
      );
      await tester.enterText(find.widgetWithText(TextField, '이메일'), 'staff@example.com');
      await tester.enterText(find.widgetWithText(TextField, '비밀번호'), 'fake-pass');
      await tester.tap(find.text('로그인'));
      await tester.pumpAndSettle();

      expect(find.byType(StaffWorkspaceScreen), approved ? findsOneWidget : findsNothing);
      if (approved) {
        await auth.signOut();
        await tester.pumpAndSettle();
        expect(find.byType(StaffWorkspaceScreen), findsNothing);
        expect(find.text('담당자 로그인'), findsOneWidget);
      } else {
        expect(auth.currentUser, isNull);
        expect(find.textContaining('담당자 권한이 필요해요'), findsOneWidget);
      }
    });
  }
}
