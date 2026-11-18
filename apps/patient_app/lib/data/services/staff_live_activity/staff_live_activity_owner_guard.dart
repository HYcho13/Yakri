import 'dart:async';

import 'package:yakri_patient/data/services/staff_live_activity/staff_live_activity_service.dart';
import 'package:yakri_patient/data/services/patient_inquiry_live_activity.dart';

/// The active display belongs to the current session and never survives a switch.
class StaffLiveActivityOwnerGuard {
  StaffLiveActivityOwnerGuard(this._service, {String? initialOwner}) : _owner = initialOwner;
  final StaffLiveActivityService _service;
  String? _owner;
  void onAuthChanged(String? owner) {
    if (_owner == owner) return;
    _owner = owner;
    unawaited(_service.stop());
    unawaited(const PatientInquiryLiveActivity().stop());
  }
}
