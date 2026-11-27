import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_pharmacy_pos/live_workspace.dart';

class FakeWorkspace implements WorkspaceRepository {
  bool fail = false;
  int logouts = 0;
  @override
  Future<List<Pharmacy>> signIn(String email, String password) async {
    if (fail) throw StateError('denied');
    return [const Pharmacy('p1', '시연 약국')];
  }

  @override
  Future<List<Inquiry>> inquiries(String pharmacyId) async {
    if (fail) throw StateError('denied');
    return [
      const Inquiry('queued', ['가상 약품'], 'demo_auto'),
    ];
  }

  @override
  Future<List<StockRecord>> inventory(String pharmacyId) async {
    if (fail) throw StateError('denied');
    return [const StockRecord('가상 재고', 3, '정', '2026-11-19T00:00:00Z', true)];
  }

  @override
  Future<void> signOut() async {
    logouts++;
  }
}

void main() {
  testWidgets('staff can choose a pharmacy and logout clears inquiry data', (
    tester,
  ) async {
    final repo = FakeWorkspace();
    await tester.pumpWidget(MaterialApp(home: LiveWorkspace(repository: repo)));
    await tester.enterText(
      find.widgetWithText(TextField, '이메일'),
      'qa@example.com',
    );
    await tester.enterText(find.widgetWithText(TextField, '비밀번호'), 'example');
    await tester.tap(find.text('로그인'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시연 약국').last);
    await tester.pumpAndSettle();
    expect(find.text('가상 약품'), findsOneWidget);
    await tester.ensureVisible(find.text('재고 기록 조회'));
    await tester.tap(find.text('재고 기록 조회'));
    await tester.pumpAndSettle();
    expect(find.text('가상 재고'), findsOneWidget);
    expect(find.textContaining('24시간 이전'), findsOneWidget);
    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();
    expect(find.text('가상 약품'), findsNothing);
    expect(find.text('가상 재고'), findsNothing);
    expect(find.text('약국 담당자 로그인'), findsOneWidget);
    expect(repo.logouts, 1);
  });
  testWidgets('refresh failure clears prior inquiries', (tester) async {
    final repo = FakeWorkspace();
    await tester.pumpWidget(MaterialApp(home: LiveWorkspace(repository: repo)));
    await tester.tap(find.text('로그인'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시연 약국').last);
    await tester.pumpAndSettle();
    expect(find.text('가상 약품'), findsOneWidget);
    repo.fail = true;
    await tester.tap(find.text('문의 새로고침'));
    await tester.pumpAndSettle();
    expect(find.text('가상 약품'), findsNothing);
    expect(find.textContaining('문의를 불러오지 못했어요'), findsOneWidget);
  });
}
