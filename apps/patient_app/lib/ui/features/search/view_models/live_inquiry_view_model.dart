import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';

enum LiveInquiryStage { creating, waiting, results, failed, cancelled }

class LiveInquiryViewModel extends ChangeNotifier {
  factory LiveInquiryViewModel({
    required InquiryRepository repository,
    required InquiryDraft draft,
    Connectivity? connectivity,
  }) => LiveInquiryViewModel._(
    repository,
    draft,
    connectivity ?? Connectivity(),
  );

  LiveInquiryViewModel._(this._repository, this._draft, this._connectivity);

  final InquiryRepository _repository;
  final InquiryDraft _draft;
  final Connectivity _connectivity;

  InquiryRecord? _record;
  List<PharmacyInquiryResponse> _responses = const [];
  LiveInquiryStage _stage = LiveInquiryStage.creating;
  String? _errorMessage;
  bool _isOffline = false;
  bool _isRefreshing = false;
  StreamSubscription<void>? _realtimeSubscription;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _clock;
  bool _disposed = false, _started = false;
  int _generation = 0;

  InquiryRecord? get record => _record;
  List<PharmacyInquiryResponse> get responses => _responses;
  LiveInquiryStage get stage => _stage;
  String? get errorMessage => _errorMessage;
  bool get isOffline => _isOffline;
  bool get isRefreshing => _isRefreshing;
  DateTime get now => DateTime.now();

  List<PharmacyInquiryResponse> get validResponses => [
    for (final response in _responses)
      if (!response.isExpiredAt(now)) response,
  ];

  List<PharmacyInquiryResponse> get expiredResponses => [
    for (final response in _responses)
      if (response.isExpiredAt(now)) response,
  ];

  Duration get remaining {
    final expiresAt = _record?.expiresAt;
    if (expiresAt == null) return Duration.zero;
    final value = expiresAt.difference(now);
    return value.isNegative ? Duration.zero : value;
  }

  Future<void> start() async {
    if (_disposed || _started) return;
    _started = true;
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      _handleConnectivity,
    );
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_disposed && _stage != LiveInquiryStage.cancelled && _record != null) {
        if (_responses.isEmpty && remaining == Duration.zero) {
          _stage = LiveInquiryStage.results;
        }
        notifyListeners();
      }
    });
    await _create();
  }

  Future<void> _create() async {
    if (_disposed) return;
    final generation = ++_generation;
    _stage = LiveInquiryStage.creating;
    _errorMessage = null;
    notifyListeners();
    try {
      final record = await _repository.createInquiry(_draft);
      if (_disposed || generation != _generation) return;
      _record = record;
      _stage = LiveInquiryStage.waiting;
      _subscribeToResponses();
      await refresh(silent: true);
    } on InquiryRepositoryException catch (error) {
      if (_disposed || generation != _generation) return;
      _errorMessage = error.message;
      _stage = LiveInquiryStage.failed;
      notifyListeners();
    }
  }

  void _subscribeToResponses() {
    final inquiryId = _record?.id;
    if (_disposed || inquiryId == null || _repository is! RealtimeInquiryRepository) return;
    _realtimeSubscription?.cancel();
    _realtimeSubscription = (_repository as RealtimeInquiryRepository)
        .watchResponseChanges(inquiryId)
        .listen((_) => refresh(silent: true));
  }

  Future<void> refresh({bool silent = false}) async {
    final inquiryId = _record?.id;
    if (_disposed || _stage == LiveInquiryStage.cancelled || inquiryId == null || _isRefreshing) {
      return;
    }
    final generation = _generation;
    _isRefreshing = true;
    if (!silent) notifyListeners();
    try {
      final responses = await _repository.fetchResponses(inquiryId);
      if (_disposed || generation != _generation) return;
      _responses = responses;
      _stage = validResponses.isNotEmpty || _responses.isNotEmpty || remaining == Duration.zero
          ? LiveInquiryStage.results
          : LiveInquiryStage.waiting;
      _errorMessage = null;
    } on InquiryRepositoryException catch (error) {
      if (_disposed || generation != _generation) return;
      if (_responses.isEmpty) {
        _errorMessage = error.message;
        _stage = LiveInquiryStage.failed;
      }
    } finally {
      if (!_disposed && generation == _generation) {
        _isRefreshing = false;
        notifyListeners();
      }
    }
  }

  Future<void> retry() async {
    if (_disposed) return;
    if (_record == null) {
      await _create();
    } else {
      await refresh();
    }
  }

  Future<void> cancel() async {
    final inquiryId = _record?.id;
    if (_disposed || inquiryId == null) return;
    final generation = ++_generation;
    _isRefreshing = false;
    try {
      final record = await _repository.cancelInquiry(inquiryId);
      if (_disposed || generation != _generation) return;
      _record = record;
      _stage = LiveInquiryStage.cancelled;
      notifyListeners();
    } on InquiryRepositoryException catch (error) {
      if (_disposed || generation != _generation) return;
      _errorMessage = error.message;
      notifyListeners();
    }
  }

  void _handleConnectivity(List<ConnectivityResult> results) {
    if (_disposed) return;
    final wasOffline = _isOffline;
    _isOffline = results.isEmpty || results.every((value) => value == ConnectivityResult.none);
    notifyListeners();
    if (wasOffline && !_isOffline) refresh(silent: true);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _generation++;
    _realtimeSubscription?.cancel();
    _connectivitySubscription?.cancel();
    _clock?.cancel();
    super.dispose();
  }
}
