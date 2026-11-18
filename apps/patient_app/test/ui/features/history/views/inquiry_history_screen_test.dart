import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/ui/features/search/views/demo_inquiry_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/ui/features/history/views/inquiry_history_screen.dart';

class _HistoryRepository implements InquiryHistoryRepository {
  int reads = 0;
  bool populated = true;
  @override
  Future<List<InquiryHistoryEntry>> fetchOwnInquiryHistory() async {
    reads++;
    if (!populated) return [];
    return [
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
}

void main() {
  testWidgets('persisted response opens details and stale status fits 320px large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: InquiryHistoryScreen(repository: _DetailedHistory()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('응답 만료 · 재확인 필요'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('응답 상세 보기'));
    await tester.tap(find.text('응답 상세 보기'));
    await tester.pumpAndSettle();
    expect(find.byType(DemoInquiryScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('empty history can refresh to persisted inquiry without restarting app', (
    tester,
  ) async {
    final repo = _HistoryRepository()..populated = false;
    await tester.pumpWidget(MaterialApp(home: InquiryHistoryScreen(repository: repo)));
    await tester.pumpAndSettle();
    expect(find.text('아직 문의 기록이 없어요'), findsOneWidget);
    repo.populated = true;
    await tester.tap(find.byTooltip('문의 기록 새로고침'));
    await tester.pumpAndSettle();
    expect(find.text('가온슈도정'), findsOneWidget);
    expect(repo.reads, 2);
  });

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

class _DetailedHistory extends _HistoryRepository implements DemoInquiryRepository {
  final row = DemoInquiry(
    id: 'history-detail',
    pharmacyName: '연결 약국',
    status: 'responded',
    expiresAt: DateTime(2099),
    respondedAt: DateTime(2020),
    responseExpiresAt: DateTime(2020),
  );
  @override
  Future<List<InquiryHistoryEntry>> fetchOwnInquiryHistory() async => [
    InquiryHistoryEntry(
      record: InquiryRecord(
        id: row.id,
        status: InquiryStatus.completed,
        radiusMeters: 1000,
        targetCount: 1,
        createdAt: DateTime(2026),
        expiresAt: row.expiresAt,
      ),
      medicineItems: const [InquiryMedicineItem(displayName: '긴 약품 이름 테스트정 10mg')],
      demoInquiry: row,
      pharmacyName: row.pharmacyName,
    ),
  ];
  @override
  Future<DemoInquiry> fetchDemo(String id) async => row;
  @override
  Future<DemoInquiry> cancelDemo(String id) async => row;
  @override
  Future<DemoInquiry> sendDemo(InquiryDraft draft, String pharmacyId) async => row;
}
