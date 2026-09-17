import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/repositories/pharmacy_repository.dart';
import 'package:yakri_patient/domain/models/pharmacy_response.dart';
import 'package:yakri_patient/domain/use_cases/sort_pharmacy_responses_by_distance.dart';

enum SearchStage { idle, requesting, completed, failed }

class MedicineSearchViewModel extends ChangeNotifier {
  MedicineSearchViewModel(
    this._repository, [
    this._sortByDistance = const SortPharmacyResponsesByDistance(),
  ]);

  final PharmacyRepository _repository;
  final SortPharmacyResponsesByDistance _sortByDistance;
  SearchStage stage = SearchStage.idle;
  List<PharmacyResponse> responses = const [];
  String? errorMessage;

  Future<void> search(String medicineName) async {
    if (medicineName.trim().isEmpty || stage == SearchStage.requesting) return;
    stage = SearchStage.requesting;
    errorMessage = null;
    notifyListeners();
    try {
      final received = await _repository.requestAvailability(
        medicineName.trim(),
      );
      responses = _sortByDistance(received);
      stage = SearchStage.completed;
    } catch (_) {
      errorMessage = '약국 문의를 완료하지 못했어요. 잠시 후 다시 시도해 주세요.';
      stage = SearchStage.failed;
    }
    notifyListeners();
  }
}
