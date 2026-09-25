import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/service_scope_repository.dart';
import 'package:yakri_patient/ui/features/home/widgets/service_scope_dialog.dart';

void main() {
  Future<void> pumpDialog(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => ServiceScopeDialog.show(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('확인 버튼은 이해했습니다를 체크해야 활성화된다', (tester) async {
    await pumpDialog(tester);

    final confirm = tester.widget<FilledButton>(
      find.byKey(ServiceScopeDialog.confirmButtonKey),
    );
    expect(confirm.onPressed, isNull);

    await tester.tap(find.byKey(ServiceScopeDialog.acknowledgeCheckboxKey));
    await tester.pumpAndSettle();

    final enabled = tester.widget<FilledButton>(
      find.byKey(ServiceScopeDialog.confirmButtonKey),
    );
    expect(enabled.onPressed, isNotNull);
  });

  testWidgets('바깥을 눌러도 고지를 건너뛸 수 없다', (tester) async {
    await pumpDialog(tester);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.byKey(ServiceScopeDialog.confirmButtonKey), findsOneWidget);
  });

  test('확인을 마치면 다시 묻지 않도록 기록된다', () async {
    final repository = InMemoryServiceScopeRepository();
    expect(await repository.isAcknowledged(), isFalse);

    await repository.markAcknowledged();

    expect(await repository.isAcknowledged(), isTrue);
  });
}
