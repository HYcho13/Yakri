import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_setup_screen.dart';

import '../../../../support/fakes.dart';

void main() {
  testWidgets('medicine, location, and radius stages preserve the inquiry draft', (
    tester,
  ) async {
    final authRepository = FakeAuthRepository(signedIn: true);
    addTearDown(authRepository.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: InquirySetupScreen(
          medicineName: '타이레놀정 500mg',
          repository: const MockPharmacyRepository(delay: Duration.zero),
          authRepository: authRepository,
          agreementRepository: FakeAgreementRepository(),
        ),
      ),
    );

    expect(find.text('이 약으로\n문의할까요?'), findsOneWidget);
    expect(find.text('타이레놀정 500mg'), findsOneWidget);

    await tester.tap(find.byKey(const Key('confirm-inquiry-medicine-button')));
    await tester.pumpAndSettle();
    expect(find.text('주변 약국을 찾으려면\n위치가 필요해요'), findsOneWidget);

    await tester.tap(find.byKey(const Key('allow-inquiry-location-button')));
    await tester.pumpAndSettle();
    expect(find.text('5곳의 참여 약국'), findsOneWidget);

    await tester.tap(find.byKey(const Key('inquiry-radius-2000')));
    await tester.pumpAndSettle();
    expect(find.text('9곳의 참여 약국'), findsOneWidget);
    expect(find.text('9곳에 한 번에 문의하기'), findsOneWidget);
  });

  testWidgets('zero-pharmacy state explains recovery and disables submission', (
    tester,
  ) async {
    final authRepository = FakeAuthRepository(signedIn: true);
    addTearDown(authRepository.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: InquirySetupScreen(
          medicineName: '테스트정',
          repository: const MockPharmacyRepository(delay: Duration.zero),
          authRepository: authRepository,
          agreementRepository: FakeAgreementRepository(),
          participantCounts: const {1000: 0, 2000: 3, 3000: 8},
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('confirm-inquiry-medicine-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('allow-inquiry-location-button')));
    await tester.pumpAndSettle();

    expect(find.textContaining('이 범위에는 참여 약국이 없어요'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('send-inquiry-button')),
    );
    expect(button.onPressed, isNull);

    await tester.tap(find.byKey(const Key('inquiry-radius-2000')));
    await tester.pumpAndSettle();
    final enabledButton = tester.widget<FilledButton>(
      find.byKey(const Key('send-inquiry-button')),
    );
    expect(enabledButton.onPressed, isNotNull);
  });

  testWidgets('setup screens support 320px width and 2x text scaling', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final authRepository = FakeAuthRepository(signedIn: true);
    addTearDown(authRepository.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: InquirySetupScreen(
            medicineName: '아주 긴 테스트 의약품 이름 정 500밀리그램',
            repository: const MockPharmacyRepository(delay: Duration.zero),
            authRepository: authRepository,
            agreementRepository: FakeAgreementRepository(),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.byKey(const Key('confirm-inquiry-medicine-button')),
      300,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('실제 위치 흐름은 서버에서 받은 반경별 참여 약국 수를 표시한다', (tester) async {
    final authRepository = FakeAuthRepository(signedIn: true);
    addTearDown(authRepository.dispose);
    final inquiryRepository = _CountingInquiryRepository();

    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: InquirySetupScreen(
          medicineName: '테스트정 5mg',
          repository: const MockPharmacyRepository(delay: Duration.zero),
          authRepository: authRepository,
          agreementRepository: FakeAgreementRepository(),
          inquiryRepository: inquiryRepository,
          locationRepository: const _FakeLocationRepository(),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('confirm-inquiry-medicine-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('allow-inquiry-location-button')));
    await tester.pumpAndSettle();

    expect(inquiryRepository.requestedRadii, [1000, 2000, 3000]);
    expect(find.text('2곳의 참여 약국'), findsOneWidget);
    await tester.tap(find.byKey(const Key('inquiry-radius-3000')));
    await tester.pumpAndSettle();
    expect(find.text('6곳의 참여 약국'), findsOneWidget);
  });
}

class _FakeLocationRepository implements LocationRepository {
  const _FakeLocationRepository();

  @override
  Future<EphemeralLocation> currentLocation() async =>
      const EphemeralLocation(latitude: 37.5, longitude: 127.0);

  @override
  Future<EphemeralLocation> locationFromAddress(String address) async =>
      const EphemeralLocation(latitude: 37.5, longitude: 127.0);

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}
}

class _CountingInquiryRepository implements InquiryRepository {
  final List<int> requestedRadii = [];

  @override
  Future<int> countNearbyParticipatingPharmacies({
    required EphemeralLocation location,
    required int radiusMeters,
  }) async {
    requestedRadii.add(radiusMeters);
    return radiusMeters ~/ 500;
  }

  @override
  Future<InquiryRecord> cancelInquiry(String inquiryId) => throw UnimplementedError();

  @override
  Future<InquiryRecord> createInquiry(InquiryDraft draft) => throw UnimplementedError();

  @override
  Future<List<PharmacyInquiryResponse>> fetchResponses(String inquiryId) async => const [];
}
