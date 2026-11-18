import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/ui/features/history/views/inquiry_history_screen.dart';

class AutoReplyHistory implements InquiryHistoryRepository, DemoInquiryRepository {
  bool replied = false;
  int reads = 0;
  String pendingStatus = 'queued';
  DemoInquiry get row => DemoInquiry(
    id: 'synthetic',
    pharmacyName: '시연 약국',
    status: replied ? 'responded' : pendingStatus,
    expiresAt: DateTime(2099),
    responseExpiresAt: replied ? DateTime(2099) : null,
    responseOrigin: replied ? 'demo_auto' : 'staff_manual',
    responses: replied
        ? const [DemoMedicineResponse(name: '공식 선택 품목', status: 'checking')]
        : const [],
  );
  @override
  Future<List<InquiryHistoryEntry>> fetchOwnInquiryHistory() async {
    reads++;
    return [
      InquiryHistoryEntry(
        record: InquiryRecord(
          id: 'synthetic',
          status: replied ? InquiryStatus.completed : InquiryStatus.open,
          radiusMeters: 1000,
          targetCount: 1,
          createdAt: DateTime(2026),
          expiresAt: DateTime(2099),
        ),
        medicineItems: const [InquiryMedicineItem(displayName: '공식 선택 품목')],
        demoInquiry: row,
      ),
    ];
  }

  @override
  Future<DemoInquiry> fetchDemo(String id) async => row;
  @override
  Future<DemoInquiry> cancelDemo(String id) async => throw UnimplementedError();
  @override
  Future<DemoInquiry> sendDemo(InquiryDraft draft, String pharmacyId) async =>
      throw UnimplementedError();
}

void main() {
  for (final pending in ['queued', 'received']) {
    testWidgets('$pending history shows unanswered and automatically reveals saved response', (
      tester,
    ) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final repo = AutoReplyHistory()..pendingStatus = pending;
      await tester.pumpWidget(MaterialApp(home: InquiryHistoryScreen(repository: repo)));
      await tester.pumpAndSettle();
      expect(find.text('미응답'), findsOneWidget);
      expect(find.text('수신 대기'), findsNothing);
      repo.replied = true;
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(
        repo.reads,
        greaterThan(1),
        reason:
            'lifecycle=${tester.binding.lifecycleState}; route=${ModalRoute.of(tester.element(find.byType(InquiryHistoryScreen)))?.isCurrent}',
      );
      expect(
        find.text('응답 도착'),
        findsOneWidget,
        reason: tester.widgetList<Text>(find.byType(Text)).map((w) => w.data).join('|'),
      );
      await tester.ensureVisible(find.text('응답 상세 보기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('응답 상세 보기'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('시연 환경의 자동 생성 응답입니다. 실제 재고 정보가 아닙니다.'), 200);
      expect(find.text('시연 환경의 자동 생성 응답입니다. 실제 재고 정보가 아닙니다.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
