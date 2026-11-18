import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/services/pending_demo_requests.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/settings/views/settings_screen.dart';

import '../../../../support/fakes.dart';

void main() {
  testWidgets('clearing pending requests requires explicit confirmation', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    final owner = auth.currentUser!.id;
    final store = PendingDemoRequests();
    final key = await store.requestId(owner, {'synthetic': 'sample'});
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: SettingsScreen(authRepository: auth, agreementRepository: FakeAgreementRepository()),
      ),
    );
    await tester.pumpAndSettle();
    final entry = find.byKey(const Key('settings-clear-pending-inquiries'));
    await tester.scrollUntilVisible(entry, 180, scrollable: find.byType(Scrollable).first);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.textContaining('중복될 수 있어요'), findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(await store.requestId(owner, {'synthetic': 'sample'}), key);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: SettingsScreen(authRepository: auth, agreementRepository: FakeAgreementRepository()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(entry, 180, scrollable: find.byType(Scrollable).first);
    await tester.tap(entry.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('확인 후 초기화'));
    await tester.pumpAndSettle();
    expect(await store.requestId(owner, {'synthetic': 'sample'}), isNot(key));
  });
}
