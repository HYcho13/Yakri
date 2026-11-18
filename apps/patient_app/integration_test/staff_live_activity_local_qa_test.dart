// Local-only QA using an explicit synthetic staff account and authorized pharmacy.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/data/services/staff_live_activity/staff_live_activity_service.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('local staff Live Activity starts after confirmed local poll', (tester) async {
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    const email = String.fromEnvironment('QA_EMAIL');
    const password = String.fromEnvironment('QA_PASSWORD');
    expect(['localhost', '127.0.0.1'], contains(Uri.parse(url).host));
    expect(email, endsWith('@example.invalid'));
    await tester.runAsync(() async {
      await Supabase.initialize(url: url, publishableKey: key);
      await Supabase.instance.client.auth.signInWithPassword(email: email, password: password);
    });
    final repo = SupabaseStaffAccountRepository(Supabase.instance.client);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: StaffWorkspaceScreen(
          repository: repo,
          onSignOut: () async {},
          onPatientMode: () {},
        ),
      ),
    );
    final toggle = find.byKey(const Key('staff-live-activity-toggle'));
    for (var i = 0; i < 100 && toggle.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 150));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
    expect(toggle, findsOneWidget);
    await Scrollable.ensureVisible(tester.element(toggle), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('잠금 화면 현황 끄기'), findsOneWidget);
    final status = await tester.runAsync(() => const StaffLiveActivityService().status());
    expect(status?.active, true);
    debugPrint('QA_ACTIVITY_STARTED: synthetic local staff, UI ready');
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 80)));
    await tester.pump();
    await const StaffLiveActivityService().stop();
  });
}
