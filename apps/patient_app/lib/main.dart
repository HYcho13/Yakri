import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/app/yakri_app.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/shared_preferences_onboarding_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_agreement_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_auth_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_agreement_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  if (supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
    );
    final client = Supabase.instance.client;
    authRepository = SupabaseAuthRepository(client);
    agreementRepository = SupabaseAgreementRepository(client);
  } else {
    authRepository = const UnavailableAuthRepository();
    agreementRepository = const UnavailableAgreementRepository();
  }

  runApp(
    YakriApp(
      authRepository: authRepository,
      agreementRepository: agreementRepository,
      onboardingRepository: SharedPreferencesOnboardingRepository(),
    ),
  );
}
