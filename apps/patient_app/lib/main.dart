import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/app/yakri_app.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/shared_preferences_onboarding_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_auth_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  final AuthRepository authRepository;
  if (supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
    );
    authRepository = SupabaseAuthRepository(Supabase.instance.client);
  } else {
    authRepository = const UnavailableAuthRepository();
  }

  runApp(
    YakriApp(
      authRepository: authRepository,
      onboardingRepository: SharedPreferencesOnboardingRepository(),
    ),
  );
}
