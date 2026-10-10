import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/features/search/view_models/pharmacy_directory_view_model.dart';

class _Directory implements PharmacyDirectoryRepository {
  final calls = <int, Completer<List<InquiryPharmacy>>>{};
  @override
  Future<List<InquiryPharmacy>> fetchNearbyDirectory({
    required EphemeralLocation location,
    required int radiusMeters,
  }) {
    final completion = Completer<List<InquiryPharmacy>>();
    calls[radiusMeters] = completion;
    return completion.future;
  }
}

void main() {
  test('all radius counts use public locations and cached selection stays consistent', () async {
    final repository = _Directory();
    final model = PharmacyDirectoryViewModel(repository);
    addTearDown(model.dispose);
    const location = EphemeralLocation(latitude: 37, longitude: 127);
    final loaded = model.loadAll(location, 1000);
    for (final radius in [1000, 2000, 3000]) {
      repository.calls[radius]!.complete(
        List.generate(
          radius ~/ 1000,
          (i) => InquiryPharmacy(
            id: '$radius-$i',
            displayName: '약국',
            address: '주소',
            distanceMeters: 100,
          ),
        ),
      );
    }
    await loaded;
    expect(model.counts, {1000: 1, 2000: 2, 3000: 3});
    await model.load(location, 3000);
    expect(model.pharmacies.length, 3);
  });

  const location = EphemeralLocation(latitude: 37, longitude: 127);
  test('older radius response cannot overwrite latest map', () async {
    final repository = _Directory();
    final model = PharmacyDirectoryViewModel(repository);
    addTearDown(model.dispose);
    final old = model.load(location, 1000);
    final latest = model.load(location, 3000);
    repository.calls[3000]!.complete([
      const InquiryPharmacy(id: 'latest', displayName: '약국', address: '주소', distanceMeters: 1200),
    ]);
    await latest;
    repository.calls[1000]!.complete([]);
    await old;
    expect(model.pharmacies.single.id, 'latest');
    expect(model.isLoading, isFalse);
  });
  test('failed query stays distinct from legitimate zero pharmacies', () async {
    final repository = _Directory();
    final model = PharmacyDirectoryViewModel(repository);
    addTearDown(model.dispose);
    final failed = model.load(location, 1000);
    repository.calls[1000]!.completeError(const InquiryRepositoryException('연결 오류'));
    await failed;
    expect(model.errorMessage, '연결 오류');
    final retried = model.load(location, 2000);
    repository.calls[2000]!.complete([]);
    await retried;
    expect(model.errorMessage, isNull);
    expect(model.pharmacies, isEmpty);
  });
}
