import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';

class PharmacyDirectoryViewModel extends ChangeNotifier {
  PharmacyDirectoryViewModel(this.repository);
  final PharmacyDirectoryRepository repository;
  List<InquiryPharmacy> pharmacies = const [];
  bool isLoading = false;
  String? errorMessage;
  final _cache = <int, List<InquiryPharmacy>>{};
  final _counts = <int, int>{};
  Map<int, int> get counts => Map.unmodifiable(_counts);
  ({double latitude, double longitude})? _location;
  int _locationGeneration = 0;
  int _generation = 0;
  bool _disposed = false;

  void _setLocation(EphemeralLocation location) {
    final key = (latitude: location.latitude, longitude: location.longitude);
    if (_location == key) return;
    _location = key;
    _locationGeneration++;
    _cache.clear();
    _counts.clear();
  }

  Future<List<InquiryPharmacy>> _fetch(EphemeralLocation location, int radius) async {
    final cached = _cache[radius];
    if (cached != null) return cached;
    final generation = _locationGeneration;
    final entries = await repository.fetchNearbyDirectory(location: location, radiusMeters: radius);
    if (!_disposed && generation == _locationGeneration) {
      _cache[radius] = List.unmodifiable(entries);
      _counts[radius] = entries.length;
      notifyListeners();
    }
    return entries;
  }

  /// Prefetches the same directory for every radius; no inquiry-count substitution.
  Future<void> loadAll(EphemeralLocation location, int selectedRadius) async {
    if (_disposed) return;
    final selected = load(location, selectedRadius);
    await Future.wait([
      selected,
      for (final radius in [1000, 2000, 3000])
        if (radius != selectedRadius)
          _fetch(location, radius).then<void>((_) {}, onError: (Object _, StackTrace _) {}),
    ]);
  }

  Future<void> load(EphemeralLocation location, int radiusMeters) async {
    if (_disposed) return;
    _setLocation(location);
    final generation = ++_generation;
    pharmacies = const [];
    errorMessage = null;
    isLoading = true;
    notifyListeners();
    try {
      final entries = await _fetch(location, radiusMeters);
      if (_disposed || generation != _generation) return;
      pharmacies = List.unmodifiable(entries);
    } on InquiryRepositoryException catch (error) {
      if (_disposed || generation != _generation) return;
      errorMessage = error.message;
    } catch (_) {
      if (_disposed || generation != _generation) return;
      errorMessage = '주변 약국 위치를 불러오지 못했어요. 다시 시도해 주세요.';
    }
    if (_disposed || generation != _generation) return;
    isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _locationGeneration++;
    super.dispose();
  }
}
