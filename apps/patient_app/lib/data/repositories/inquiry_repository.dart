import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';

abstract interface class InquiryRepository {
  Future<int> countNearbyParticipatingPharmacies({
    required EphemeralLocation location,
    required int radiusMeters,
  });

  Future<InquiryRecord> createInquiry(InquiryDraft draft);

  Future<InquiryRecord> cancelInquiry(String inquiryId);

  Future<List<PharmacyInquiryResponse>> fetchResponses(String inquiryId);
}

abstract interface class RealtimeInquiryRepository {
  Stream<void> watchResponseChanges(String inquiryId);
}

abstract interface class InquiryHistoryRepository {
  Future<List<InquiryHistoryEntry>> fetchOwnInquiryHistory();
}

abstract interface class PatientFollowupRepository {
  Future<void> submitResponseFeedback({
    required String responseId,
    required String reason,
    String? memo,
  });

  Future<void> planVisit({
    required String responseId,
    required int afterMinutes,
  });

  Future<void> finishVisit({
    required String responseId,
    required bool completed,
  });
}

class InquiryRepositoryException implements Exception {
  const InquiryRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Public location browsing is independent of inquiry eligibility.
abstract interface class PharmacyDirectoryRepository {
  Future<List<InquiryPharmacy>> fetchNearbyDirectory({
    required EphemeralLocation location,
    required int radiusMeters,
  });
}
