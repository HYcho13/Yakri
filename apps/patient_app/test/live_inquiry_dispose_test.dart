import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/features/search/view_models/live_inquiry_view_model.dart';

class Network implements Connectivity {
  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => const Stream.empty();
  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [ConnectivityResult.wifi];
}

class Repo implements InquiryRepository {
  final lateResponses = Completer<List<PharmacyInquiryResponse>>();
  @override
  Future<InquiryRecord> createInquiry(InquiryDraft d) async => InquiryRecord(
    id: 'audit',
    status: InquiryStatus.open,
    radiusMeters: 1000,
    targetCount: 1,
    createdAt: DateTime.now(),
    expiresAt: DateTime.now().add(const Duration(minutes: 10)),
  );
  @override
  Future<List<PharmacyInquiryResponse>> fetchResponses(String id) => lateResponses.future;
  @override
  Future<int> countNearbyParticipatingPharmacies({
    required EphemeralLocation location,
    required int radiusMeters,
  }) async => 1;
  @override
  Future<InquiryRecord> cancelInquiry(String id) => throw UnimplementedError();
}

void main() {
  test('late response after dispose must not notify a disposed LiveInquiryViewModel', () async {
    final r = Repo();
    final vm = LiveInquiryViewModel(
      repository: r,
      draft: InquiryDraft(
        medicineItems: const [InquiryMedicineItem(displayName: 'audit')],
        radiusMeters: 1000,
        location: const EphemeralLocation(latitude: 37, longitude: 127),
      ),
      connectivity: Network(),
    );
    final pending = vm.start();
    await Future<void>.delayed(Duration.zero);
    vm.dispose();
    r.lateResponses.complete([]);
    await expectLater(pending, completes);
  });
}
