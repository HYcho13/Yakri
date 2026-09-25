import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/supabase_agreement_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_auth_repository.dart';
import 'package:yakri_patient/ui/features/auth/views/auth_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('configured app reaches the live Auth service without creating an account', (
    tester,
  ) async {
    const url = String.fromEnvironment('SUPABASE_URL');
    const publishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    expect(url, isNotEmpty);
    expect(publishableKey, startsWith('sb_publishable_'));

    await Supabase.initialize(url: url, publishableKey: publishableKey);
    final client = Supabase.instance.client;
    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          repository: SupabaseAuthRepository(client),
          agreementRepository: SupabaseAgreementRepository(client),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('인증 서버 설정이 없어'), findsNothing);

    await tester.enterText(
      find.byKey(const Key('auth-email-field')),
      'yakri-connection-probe@example.invalid',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-field')),
      'invalid-probe-password',
    );
    final submit = find.byKey(const Key('auth-submit-button'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();

    for (var attempt = 0; attempt < 20; attempt++) {
      if (find.text('이메일 또는 비밀번호를 확인해 주세요.').evaluate().isNotEmpty) break;
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await tester.pump();
    }
    expect(find.text('이메일 또는 비밀번호를 확인해 주세요.'), findsOneWidget);
  });
}
