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
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      _handleConnectivity,
    );
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_record != null) {
        if (_responses.isEmpty && remaining == Duration.zero) {
          _stage = LiveInquiryStage.results;
        }
        notifyListeners();
      }
    });
    await _create();
  }

  Future<void> _create() async {
    _stage = LiveInquiryStage.creating;
    _errorMessage = null;
    notifyListeners();
    try {
      _record = await _repository.createInquiry(_draft);
      _stage = LiveInquiryStage.waiting;
      _subscribeToResponses();
      await refresh(silent: true);
    } on InquiryRepositoryException catch (error) {
      _errorMessage = error.message;
      _stage = LiveInquiryStage.failed;
      notifyListeners();
    }
  }

  void _subscribeToResponses() {
    final inquiryId = _record?.id;
    if (inquiryId == null || _repository is! RealtimeInquiryRepository) return;
    _realtimeSubscription?.cancel();
    _realtimeSubscription = (_repository as RealtimeInquiryRepository)
        .watchResponseChanges(inquiryId)
        .listen((_) => refresh(silent: true));
  }

  Future<void> refresh({bool silent = false}) async {
    final inquiryId = _record?.id;
    if (inquiryId == null || _isRefreshing) return;
    _isRefreshing = true;
    if (!silent) notifyListeners();
    try {
      _responses = await _repository.fetchResponses(inquiryId);
      _stage = validResponses.isNotEmpty || _responses.isNotEmpty || remaining == Duration.zero
          ? LiveInquiryStage.results
          : LiveInquiryStage.waiting;
      _errorMessage = null;
    } on InquiryRepositoryException catch (error) {
      if (_responses.isEmpty) {
        _errorMessage = error.message;
        _stage = LiveInquiryStage.failed;
      }
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  Future<void> retry() async {
    if (_record == null) {
      await _create();
    } else {
      await refresh();
    }
  }

  Future<void> cancel() async {
    final inquiryId = _record?.id;
    if (inquiryId == null) return;
    try {
      _record = await _repository.cancelInquiry(inquiryId);
      _stage = LiveInquiryStage.cancelled;
      notifyListeners();
    } on InquiryRepositoryException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
    }
  }

  void _handleConnectivity(List<ConnectivityResult> results) {
    final wasOffline = _isOffline;
    _isOffline = results.isEmpty || results.every((value) => value == ConnectivityResult.none);
    notifyListeners();
    if (wasOffline && !_isOffline) refresh(silent: true);
  }

  @override
  void dispose() {
    _realtimeSubscription?.cancel();
    _connectivitySubscription?.cancel();
    _clock?.cancel();
    super.dispose();
  }
}
