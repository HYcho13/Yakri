import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';

/// Reads persisted owner-scoped records; never stores transient response content.
class DemoInquiryHistoryLoader {
  DemoInquiryHistoryLoader({
    required this.currentUserId,
    required this.readRows,
    DateTime Function()? now,
  }) : now = now ?? DateTime.now;
  final String? Function() currentUserId;
  final Future<List<Map<String, dynamic>>> Function(String ownerId) readRows;
  final DateTime Function() now;

  Future<List<InquiryHistoryEntry>> load() async {
    final owner = currentUserId();
    if (owner == null) return const [];
    final rows = await readRows(owner).timeout(const Duration(seconds: 12));
    if (currentUserId() != owner) return const [];
    final time = now();
    final entries = <InquiryHistoryEntry>[];
    for (final row in rows) {
      // Defense in depth; the query filter and RLS remain authoritative.
      if (row['patient_id'] != owner) continue;
      final expires = DateTime.parse(row['expires_at'] as String);
      final status = switch (row['status']) {
        'responded' => InquiryStatus.completed,
        'cancelled' => InquiryStatus.cancelled,
        'expired' => InquiryStatus.expired,
        'queued' ||
        'received' => expires.isAfter(time) ? InquiryStatus.open : InquiryStatus.expired,
        _ => throw const FormatException('Unsupported inquiry history status'),
      };
      entries.add(
        InquiryHistoryEntry(
          record: InquiryRecord(
            id: row['id'] as String,
            status: status,
            radiusMeters: (row['radius_meters'] as num).toInt(),
            targetCount: 1,
            createdAt: DateTime.parse(row['created_at'] as String),
            expiresAt: expires,
            closedAt: row['responded_at'] is String
                ? DateTime.parse(row['responded_at'] as String)
                : null,
          ),
          demoInquiry: DemoInquiry.fromMap({
            ...row,
            'response_items':
                DateTime.tryParse(row['response_expires_at'] as String? ?? '')?.isAfter(time) ==
                    true
                ? row['response_items'] ?? const <Object?>[]
                : const <Object?>[],
          }),
          pharmacyName: row['pharmacy_name'] as String?,
          medicineItems: [
            for (final raw in row['medicine_items'] as List)
              InquiryMedicineItem(
                displayName: (raw as Map)['displayName'] as String,
                productCode: raw['productCode'] as String?,
                ingredientCode: raw['ingredientCode'] as String?,
                dosageForm: raw['dosageForm'] as String?,
                strength: raw['strength'] as String?,
              ),
          ],
        ),
      );
    }
    entries.sort((a, b) => b.record.createdAt.compareTo(a.record.createdAt));
    return List.unmodifiable(entries);
  }
}
