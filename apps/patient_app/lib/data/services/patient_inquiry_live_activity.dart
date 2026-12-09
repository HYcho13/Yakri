import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';

/// Displays inquiry progress; medicine names are sent only after explicit opt-in.
class PatientInquiryLiveActivity {
  const PatientInquiryLiveActivity({MethodChannel? channel})
    : _channel =
          channel ??
          const MethodChannel('kr.ac.daelim.yakri/staff_live_activity');
  final MethodChannel _channel;
  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<bool> update(
    DemoInquiry record, {
    List<String> medicineNames = const [],
    bool showMedicine = false,
    bool remoteUpdates = false,
  }) async {
    if (!_supported) return false;
    final phase = switch (record.phaseAt(DateTime.now())) {
      DemoInquiryPhase.waitingReceipt => 'waiting',
      DemoInquiryPhase.waitingResponse => 'received',
      DemoInquiryPhase.responseReady =>
        record.responseOrigin == 'demo_auto' ? 'answered_demo' : 'answered',
      DemoInquiryPhase.cancelled => 'cancelled',
      DemoInquiryPhase.expired => 'expired',
      _ => 'unavailable',
    };
    final expiry = phase == 'answered' || phase == 'answered_demo'
        ? record.responseExpiresAt
        : (phase == 'waiting' || phase == 'received' ? record.expiresAt : null);
    final names = showMedicine
        ? medicineNames
              .map((name) => name.replaceAll(RegExp(r'[\r\n\t]+'), ' ').trim())
              .where((name) => name.isNotEmpty)
              .toList()
        : <String>[];
    final runes = names.isEmpty ? <int>[] : names.first.runes.toList();
    final first =
        String.fromCharCodes(runes.take(36)) + (runes.length > 36 ? '…' : '');
    final summary = names.isEmpty
        ? null
        : '$first${names.length > 1 ? ' 외 ${names.length - 1}개' : ''}';
    try {
      return await _channel
              .invokeMethod<bool>('patientUpdate', {
                'phase': phase,
                if (remoteUpdates) 'remoteUpdates': true,
                if (expiry != null)
                  'validUntilMillis': expiry.millisecondsSinceEpoch,
                ...?(summary == null ? null : {'medicineSummary': summary}),
              })
              .timeout(const Duration(seconds: 2)) ==
          true;
    } on Exception {
      return false;
    }
  }

  Future<String?> remoteToken() async {
    if (!_supported) return null;
    for (var attempt = 0; attempt < 12; attempt++) {
      try {
        final result = await _channel
            .invokeMethod<String>('patientActivityToken')
            .timeout(const Duration(seconds: 1));
        if (result != null) return result;
      } on Exception {
        return null;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return null;
  }

  Future<bool> stop() async {
    if (!_supported) return false;
    try {
      return await _channel
              .invokeMethod<bool>('patientStop')
              .timeout(const Duration(seconds: 2)) ==
          true;
    } on Exception {
      return false;
    }
  }
}
