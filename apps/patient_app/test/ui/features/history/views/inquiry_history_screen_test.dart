import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/ui/features/history/views/inquiry_history_screen.dart';

class _HistoryRepository implements InquiryHistoryRepository {
  @override
  Future<List<InquiryHistoryEntry>> fetchOwnInquiryHistory() async => [
    InquiryHistoryEntry(
      record: InquiryRecord(
        id: 'inquiry-1',
        status: InquiryStatus.completed,
        radiusMeters: 1000,
        targetCount: 5,
        createdAt: DateTime(2026, 9, 17),
        expiresAt: DateTime(2026, 9, 17, 1),
      ),
      medicineItems: const [InquiryMedicineItem(displayName: '가온슈도정')],
    ),
  ];
}

void main() {
  testWidgets('지난 문의에서 같은 약 다시 문의 콜백을 실행한다', (tester) async {
    InquiryHistoryEntry? repeated;
    await tester.pumpWidget(
      MaterialApp(
        home: InquiryHistoryScreen(
          repository: _HistoryRepository(),
          onRepeat: (entry) => repeated = entry,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('가온슈도정'), findsOneWidget);
    await tester.tap(find.text('같은 약으로 다시 문의'));
    expect(repeated?.medicineItems.single.displayName, '가온슈도정');
  });
}
