import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/symptom_search_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/symptom_medicine.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/home/views/home_screen.dart';

import '../support/fakes.dart';

class SymptomRepository implements SymptomSearchRepository {
  @override
  Future<SymptomSearchResult> search(SymptomKeyword symptom) async => SymptomSearchResult.fromMap({
    'fetchedAt': '2026-09-26T00:00:00Z',
    'items': [
      {
        'itemSeq': '202000001',
        'itemName': '테스트정 500mg',
        'manufacturer': '테스트 제조사',
        'efficacy': '두통 완화',
        'warning': '',
        'precautions': '',
        'interactions': '',
        'sideEffects': '',
        'updatedAt': '2026-09-26',
      },
    ],
  });
}

void main() {
  testWidgets('nearby shortcut reaches range through address without symptom or inquiry', (
    tester,
  ) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: HomeScreen(
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
          symptomSearchRepository: SymptomRepository(),
          locationRepository: const _LocationRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('symptom-search-button')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('nearby-pharmacies-button')));
    await tester.tap(find.byKey(const Key('nearby-pharmacies-button')));
    await tester.pumpAndSettle();
    final change = find.text('위치 다시 설정');
    await tester.scrollUntilVisible(change, 150);
    await tester.tap(change);
    await tester.pumpAndSettle();
    await tester.tap(find.text('주소로 직접 설정'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('inquiry-address-field')), '역삼동');
    await tester.tap(find.byKey(const Key('confirm-inquiry-address-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('location-result-0')));
    await tester.pumpAndSettle();
    expect(find.text('주변 약국 찾기'), findsOneWidget);
    expect(find.byKey(const Key('send-inquiry-button')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _LocationRepository implements LocationRepository {
  const _LocationRepository();

  @override
  Future<EphemeralLocation> currentLocation() async =>
      const EphemeralLocation(latitude: 37.5, longitude: 127.0);

  @override
  Future<EphemeralLocation> locationFromAddress(String address) => currentLocation();

  @override
  Future<List<LocationSearchResult>> searchPlaces(String query) async => [
    LocationSearchResult(
      name: query,
      address: '서울특별시 강남구 $query',
      category: '주소',
      location: const EphemeralLocation(latitude: 37.5, longitude: 127.0),
    ),
  ];

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}
}
