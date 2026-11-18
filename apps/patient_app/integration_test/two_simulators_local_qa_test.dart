// Isolated local-only QA. No hosted endpoint or real account can be used.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/data/repositories/staff_account_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_agreement_repository.dart';
import 'package:yakri_patient/data/repositories/supabase_auth_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/pharmacy/views/staff_workspace_screen.dart';
import 'package:yakri_patient/ui/features/search/views/demo_inquiry_screen.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_setup_screen.dart';

class SyntheticLocation
    implements LocationRepository, LocationPermissionReader, LocationPermissionPromptReader {
  @override
  Future<EphemeralLocation> currentLocation() async =>
      const EphemeralLocation(latitude: 37.5665, longitude: 126.978);
  @override
  Future<bool> hasLocationPermission() async => true;
  @override
  Future<bool> needsLocationPermissionPrompt() async => false;
  @override
  Future<EphemeralLocation> locationFromAddress(String address) => currentLocation();
  @override
  Future<void> openAppSettings() async {}
  @override
  Future<void> openLocationSettings() async {}
  @override
  Future<List<LocationSearchResult>> searchPlaces(String query) async => [];
}

Future<void> waitVisible(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 100; i++) {
    await tester.pump(const Duration(milliseconds: 150));
    if (finder.evaluate().isNotEmpty) return;
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }
  expect(finder, findsWidgets);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const endpoint = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  const email = String.fromEnvironment('QA_EMAIL');
  const password = String.fromEnvironment('QA_PASSWORD');
  const pharmacy = String.fromEnvironment('QA_PHARMACY_ID');
  const code = String.fromEnvironment('QA_MEDICINE_CODE');
  const phase = String.fromEnvironment('QA_PHASE');
  testWidgets('local synthetic two-device phase: $phase', (tester) async {
    expect(['localhost', '127.0.0.1'], contains(Uri.parse(endpoint).host));
    expect(email, endsWith('@example.invalid'));
    expect(code, startsWith('qa-sim-'));
    await tester.runAsync(() async {
      await Supabase.initialize(url: endpoint, publishableKey: key);
      await Supabase.instance.client.auth.signInWithPassword(email: email, password: password);
    });
    final client = Supabase.instance.client;
    final repo = SupabaseDemoInquiryRepository(client);
    final staff = SupabaseStaffAccountRepository(client);
    if (phase == 'send') {
      await tester.pumpWidget(
        MaterialApp(
          theme: YakriTheme.light,
          home: InquirySetupScreen(
            medicineName: 'QA 합성 시험약 정',
            medicineItems: [InquiryMedicineItem(displayName: 'QA 합성 시험약 정', productCode: code)],
            repository: const MockPharmacyRepository(),
            authRepository: SupabaseAuthRepository(client),
            agreementRepository: SupabaseAgreementRepository(client),
            inquiryRepository: repo,
            locationRepository: SyntheticLocation(),
          ),
        ),
      );
      final list = find.byKey(const Key('choose-pharmacy-list'));
      await waitVisible(tester, list);
      await tester.scrollUntilVisible(list, 150);
      await tester.tap(list);
      await tester.pumpAndSettle();
      final ph = find.byKey(ValueKey('pharmacy-list-$pharmacy'));
      await waitVisible(tester, ph);
      await tester.tap(ph);
      await tester.pumpAndSettle();
      final review = find.byKey(const Key('send-inquiry-button'));
      await tester.scrollUntilVisible(review, 150);
      await tester.tap(review);
      await tester.pumpAndSettle();
      final confirm = find.byKey(const Key('confirm-inquiry-send'));
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await waitVisible(tester, find.byType(DemoInquiryScreen));
      expect(find.byType(DemoInquiryScreen), findsOneWidget);
    } else if (phase == 'reply') {
      final inquiries = await tester.runAsync(() => staff.inquiries(pharmacy));
      final queued = inquiries!.where((entry) => entry.record.status == 'queued').toList();
      expect(queued, isNotEmpty);
      final id = queued.first.record.id;
      await tester.pumpWidget(
        MaterialApp(
          theme: YakriTheme.light,
          home: StaffWorkspaceScreen(
            repository: staff,
            onSignOut: () async {},
            onPatientMode: () {},
          ),
        ),
      );
      final choice = find.byKey(ValueKey('staff-response-$id-0-consultation_possible'));
      await waitVisible(tester, choice);
      await Scrollable.ensureVisible(tester.element(choice), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(choice);
      await tester.pumpAndSettle();
      final send = find.byKey(ValueKey('staff-send-$id'));
      await Scrollable.ensureVisible(tester.element(send), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(send);
      await waitVisible(tester, find.text('응답을 저장했어요.'));
      expect(find.text('응답을 저장했어요.'), findsWidgets);
    } else if (phase == 'verify') {
      final rows = await tester.runAsync(
        () async => await client
            .from('demo_inquiries')
            .select()
            .eq('patient_id', client.auth.currentUser!.id)
            .order('created_at', ascending: false)
            .limit(1),
      );
      final record = DemoInquiry.fromMap(Map<String, dynamic>.from(rows!.first));
      expect(record.status, 'responded');
      expect(rows.first['response_origin'], 'staff_manual');
      await tester.pumpWidget(
        MaterialApp(
          theme: YakriTheme.light,
          home: DemoInquiryScreen(
            repository: repo,
            draft: InquiryDraft(
              medicineItems: [InquiryMedicineItem(displayName: 'QA 합성 시험약 정', productCode: code)],
              radiusMeters: 1000,
              location: const EphemeralLocation(latitude: 37.5665, longitude: 126.978),
            ),
            pharmacies: const [],
            initialRecord: record,
          ),
        ),
      );
      await waitVisible(tester, find.text('담당자의 응답이 도착했어요'));
      expect(find.text('담당자의 응답이 도착했어요'), findsOneWidget);
    } else {
      fail('Unknown local QA phase');
    }
  });
}
