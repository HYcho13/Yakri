import 'package:yakri_patient/ui/features/presentation/presentation_app.dart';
import 'package:yakri_patient/data/repositories/saved_pharmacy_repository.dart';
import 'package:yakri_patient/ui/core/widgets/saved_pharmacy_scope.dart';
import 'package:yakri_patient/data/repositories/app_language_repository.dart';
import 'package:yakri_patient/domain/models/app_language.dart';
import 'package:yakri_patient/data/repositories/app_preferences_repository.dart';
import 'package:yakri_patient/ui/core/preferences/app_preferences_controller.dart';
import 'package:yakri_patient/ui/core/localization/app_language_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:kakao_map_sdk/kakao_map_sdk.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/app/yakri_app.dart';
import 'package:yakri_patient/data/repositories/agreement_repository.dart';
import 'package:yakri_patient/data/repositories/auth_repository.dart';
import 'package:yakri_patient/data/repositories/device_location_repository.dart';
import 'package:yakri_patient/data/repositories/kakao_location_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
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
import 'package:yakri_patient/data/repositories/supabase_saved_medicine_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_agreement_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_auth_repository.dart';
import 'package:yakri_patient/data/repositories/unavailable_medicine_catalog_repository.dart';
import 'package:yakri_patient/ui/core/map/kakao_map_availability.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (const bool.fromEnvironment('YAKRI_PRESENTATION_UI')) {
    runApp(const PresentationApp(terminal: false));
    return;
  }

  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  const kakaoNativeAppKey = String.fromEnvironment('KAKAO_NATIVE_APP_KEY');
  if (!kIsWeb && kakaoNativeAppKey.isNotEmpty) {
    try {
      await KakaoMapSdk.instance.initialize(kakaoNativeAppKey);
      KakaoMapAvailability.ready = true;
    } catch (_) {
      // Keep the existing map available when the native key is not configured correctly.
      KakaoMapAvailability.ready = false;
    }
  }

  final AuthRepository authRepository;
  final AgreementRepository agreementRepository;
  final MedicineCatalogRepository medicineCatalogRepository;
  final InquiryRepository? inquiryRepository;
  final SavedMedicineRepository savedMedicineRepository;
  final LocationRepository locationRepository;
  if (supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
    );
    final client = Supabase.instance.client;
    authRepository = SupabaseAuthRepository(client);
    agreementRepository = SupabaseAgreementRepository(client);
    medicineCatalogRepository = SupabaseMedicineCatalogRepository(client);
    inquiryRepository = const bool.fromEnvironment('YAKRI_DEMO_MODE', defaultValue: true)
        ? SupabaseDemoInquiryRepository(client)
        : SupabaseInquiryRepository.fromClient(client);
    savedMedicineRepository = SupabaseSavedMedicineRepository(client);
    locationRepository = KakaoLocationRepository(DeviceLocationRepository(), client);
  } else {
    authRepository = const UnavailableAuthRepository();
    agreementRepository = const UnavailableAgreementRepository();
    medicineCatalogRepository = const UnavailableMedicineCatalogRepository();
    inquiryRepository = null;
    savedMedicineRepository = const SharedPreferencesSavedMedicineRepository();
    locationRepository = DeviceLocationRepository();
  }

  final pageLanguage = kIsWeb
      ? switch (Uri.base.queryParameters['lang']) {
          'ko' => AppLanguage.korean,
          'en' => AppLanguage.english,
          _ => null,
        }
      : null;
  final languageController = await AppLanguageController.load(
    const SharedPreferencesAppLanguageRepository(),
    initialOverride: pageLanguage,
  );
  final preferencesController = await AppPreferencesController.load(
    const SharedPreferencesAppPreferencesRepository(),
  );
  runApp(
    SavedPharmacyScope(
      repository: SharedPreferencesSavedPharmacyRepository(
        currentUserId: () => authRepository.currentUser?.id,
      ),
      child: YakriApp(
        languageController: languageController,
        preferencesController: preferencesController,
        // Paused pending the legal review recorded in LEGAL_COMPLIANCE.md.
        // A build flag must not reopen the symptom-to-product flow.
        symptomSearchRepository: null,
        authRepository: authRepository,
        agreementRepository: agreementRepository,
        medicineCatalogRepository: medicineCatalogRepository,
        savedMedicineRepository: savedMedicineRepository,
        onboardingRepository: SharedPreferencesOnboardingRepository(),
        serviceScopeRepository: SharedPreferencesServiceScopeRepository(),
        inquiryRepository: inquiryRepository,
        locationRepository: locationRepository,
        prescriptionOcrRepository: kIsWeb ? null : DevicePrescriptionOcrRepository(),
      ),
    ),
  );
}
