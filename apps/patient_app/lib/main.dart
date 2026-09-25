import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/app/yakri_app.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/device_location_repository.dart';
import 'package:yakri_patient/data/repositories/device_prescription_ocr_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/saved_medicine_repository.dart';
import 'package:yakri_patient/data/repositories/service_scope_repository.dart';
import 'package:yakri_patient/data/repositories/shared_preferences_onboarding_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_agreement_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_auth_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_medicine_catalog_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_agreement_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_auth_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_medicine_catalog_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final MedicineCatalogRepository medicineCatalogRepository;
  final InquiryRepository? inquiryRepository;
  if (supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
    );
    final client = Supabase.instance.client;
    authRepository = SupabaseAuthRepository(client);
    agreementRepository = SupabaseAgreementRepository(client);
    medicineCatalogRepository = SupabaseMedicineCatalogRepository(client);
    inquiryRepository = SupabaseInquiryRepository.fromClient(client);
  } else {
    authRepository = const UnavailableAuthRepository();
    agreementRepository = const UnavailableAgreementRepository();
    medicineCatalogRepository = const UnavailableMedicineCatalogRepository();
    inquiryRepository = null;
  }

  runApp(
    YakriApp(
      authRepository: authRepository,
      agreementRepository: agreementRepository,
      medicineCatalogRepository: medicineCatalogRepository,
      savedMedicineRepository: SharedPreferencesSavedMedicineRepository(),
      onboardingRepository: SharedPreferencesOnboardingRepository(),
      serviceScopeRepository: SharedPreferencesServiceScopeRepository(),
      inquiryRepository: inquiryRepository,
      locationRepository: DeviceLocationRepository(),
      prescriptionOcrRepository: DevicePrescriptionOcrRepository(),
    ),
  );
}
