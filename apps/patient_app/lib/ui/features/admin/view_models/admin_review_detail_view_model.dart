import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:yakri_patient/data/repositories/admin_review_repository.dart';
import 'package:yakri_patient/domain/models/admin_review.dart';

class AdminReviewDetailViewModel extends ChangeNotifier {
  AdminReviewDetailViewModel(this.repository, this.application);
  final AdminReviewRepository repository;
  final AdminApplication application;
  AdminProof? proof;
  bool busy = false, denied = false, conflict = false, paused = false, _disposed = false;
  String? error;
  bool licenseVerified = false, identityVerified = false, affiliationVerified = false;
  int _proofGeneration = 0, _lifecycleGeneration = 0;
  bool _saving = false;
  Timer? _timeout;
  bool canSubmit(AdminDecision decision, String note) =>
      !busy &&
      !_saving &&
      !denied &&
      !paused &&
      !conflict &&
      note.trim().length >= 5 &&
      note.trim().length <= 500 &&
      (decision == AdminDecision.approve
          ? application.canApprove && licenseVerified && identityVerified && affiliationVerified
          : decision == AdminDecision.reject
          ? application.status == ReviewStatus.pending
          : application.status == ReviewStatus.approved);
  void check(int index, bool value) {
    if (busy || denied || paused) return;
    switch (index) {
      case 0:
        licenseVerified = value;
      case 1:
        identityVerified = value;
      case 2:
        affiliationVerified = value;
    }
    notifyListeners();
  }

  void hideProof() {
    _proofGeneration++;
    _timeout?.cancel();
    proof = null;
    notifyListeners();
  }

  void pause() {
    paused = true;
    _lifecycleGeneration++;
    busy = _saving;
    licenseVerified = false;
    identityVerified = false;
    affiliationVerified = false;
    hideProof();
  }

  Future<void> resume() async {
    final lifecycle = ++_lifecycleGeneration;
    try {
      final allowed = await repository.allowed();
      if (_disposed || lifecycle != _lifecycleGeneration) return;
      denied = !allowed;
      paused = false;
      if (!allowed) error = '관리자 권한이 변경됐어요.';
      notifyListeners();
    } catch (_) {
      if (_disposed || lifecycle != _lifecycleGeneration) return;
      denied = true;
      paused = false;
      error = '관리자 권한을 확인하지 못했어요. 목록에서 다시 확인해 주세요.';
      notifyListeners();
    }
  }

  Future<void> reveal() async {
    if (busy || denied || paused) return;
    hideProof();
    final gen = _proofGeneration;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final value = await repository.proof(application.id);
      if (_disposed || gen != _proofGeneration) return;
      proof = value;
      _timeout = Timer(const Duration(seconds: 55), hideProof);
    } on AdminReviewException catch (e) {
      if (_disposed || gen != _proofGeneration) return;
      error = e.message;
      denied = e.accessDenied;
    } catch (_) {
      if (_disposed || gen != _proofGeneration) return;
      error = '증빙 정보를 확인하지 못했어요.';
    }
    if (_disposed || gen != _proofGeneration) return;
    busy = false;
    notifyListeners();
  }

  Future<bool> submit(AdminDecision decision, String note) async {
    if (!canSubmit(decision, note)) return false;
    _saving = true;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await repository.review(
        application,
        decision,
        note,
        licenseVerified: licenseVerified,
        identityVerified: identityVerified,
        affiliationVerified: affiliationVerified,
      );
      if (_disposed) return false;
      _saving = false;
      busy = false;
      hideProof();
      return true;
    } on AdminReviewException catch (e) {
      if (_disposed) return false;
      error = e.message;
      denied = e.accessDenied;
      conflict = e.conflict;
    } catch (_) {
      if (_disposed) return false;
      error = '검토 결과를 저장하지 못했어요.';
    }
    if (_disposed) return false;
    _saving = false;
    busy = false;
    if (denied) hideProof();
    notifyListeners();
    return false;
  }

  @override
  void dispose() {
    _disposed = true;
    _proofGeneration++;
    _timeout?.cancel();
    proof = null;
    super.dispose();
  }
}
