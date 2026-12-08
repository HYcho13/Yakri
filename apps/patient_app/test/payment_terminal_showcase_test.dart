import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/payment_terminal_showcase.dart';
import '../tool/counter_showcase/counter_controls.dart';

void main() {
  testWidgets('counter without a native WebView can open its real sign-in route', (tester) async {
    await tester.pumpWidget(
      PaymentTerminalShowcase(
        liveWorkspace: (_) => const Scaffold(body: Text('QA live workspace route')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('약국 담당자 로그인'));
    await tester.pumpAndSettle();
    expect(find.text('QA live workspace route'), findsOneWidget);
  });

  for (final size in [
    const Size(744, 1133),
    const Size(1133, 744),
    const Size(834, 1210),
    const Size(1210, 834),
  ]) {
    testWidgets('counter payment can fail, retry and complete at $size', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const PaymentTerminalShowcase());
      expect(find.byKey(const Key('yakri-splash')), findsOneWidget);
      await tester.pumpAndSettle();
      await tester.tap(find.text('설정'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('결제 열기'),
        250,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('결제 열기'));
      await tester.pumpAndSettle();
      expect(find.text('12,500원'), findsOneWidget);
      await tester.tap(find.byTooltip('수량 늘리기'));
      await tester.pumpAndSettle();
      expect(find.text('25,000원'), findsOneWidget);
      expect(
        find.byKey(const Key('payment-wide-layout')),
        size.width > size.height ? findsOneWidget : findsNothing,
      );
      final request = find.widgetWithText(CounterButton, '결제 요청');
      expect(tester.widget<CounterButton>(request).onPressed, isNull);
      await tester.tap(find.text('카드'));
      await tester.pumpAndSettle();
      await tester.tap(request);
      await tester.pumpAndSettle();
      expect(find.text('승인 대기'), findsOneWidget);
      await tester.tap(find.text('실패 시연'));
      await tester.pumpAndSettle();
      expect(find.text('시연 결제 실패'), findsOneWidget);
      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();
      expect(find.text('선택한 결제 수단 · 카드'), findsOneWidget);
      await tester.tap(find.text('승인 시연'));
      await tester.pumpAndSettle();
      expect(find.text('시연 결제 완료'), findsOneWidget);
      await tester.tap(find.text('다음 시연 시작'));
      await tester.pumpAndSettle();
      expect(tester.widget<CounterButton>(request).onPressed, isNull);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('counter requires each inquiry response and a reviewed stock import', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(834, 1210);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const PaymentTerminalShowcase());
    await tester.pumpAndSettle();
    await tester.tap(find.text('시연 품목 A 외 1개'));
    await tester.pumpAndSettle();
    final send = find.widgetWithText(CounterButton, '시연 응답 보내기');
    await tester.tap(find.text('보유 확인').first);
    await tester.pumpAndSettle();
    expect(tester.widget<CounterButton>(send).onPressed, isNull);
    await tester.tap(find.text('미보유').last);
    await tester.pumpAndSettle();
    await tester.tap(send);
    await tester.pumpAndSettle();
    await tester.tap(find.text('문의 목록으로'));
    await tester.pumpAndSettle();
    expect(find.text('응답 완료 1'), findsOneWidget);

    await tester.tap(find.text('파일 올리기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('가상 CSV 불러오기'));
    await tester.pumpAndSettle();
    final apply = find.widgetWithText(CounterButton, '시연 재고에 반영');
    expect(tester.widget<CounterButton>(apply).onPressed, isNull);
    await tester.tap(find.text('품목과 수량을 확인했어요'));
    await tester.pumpAndSettle();
    await tester.tap(apply);
    await tester.pumpAndSettle();
    await tester.tap(find.text('재고 기록 보기'));
    await tester.pumpAndSettle();
    expect(find.text('16개'), findsOneWidget);
    expect(find.text('0개'), findsOneWidget);
  });

  testWidgets('mockup settings organize controls and synchronize intake state', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(744, 1133);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const PaymentTerminalShowcase());
    await tester.pumpAndSettle();
    await tester.tap(find.text('설정'));
    await tester.pumpAndSettle();
    expect(find.text('알림·화면'), findsOneWidget);
    expect(find.text('재고 연동'), findsOneWidget);
    expect(find.text('기기'), findsOneWidget);
    await tester.ensureVisible(find.text('잠시 멈추기'));
    await tester.tap(find.text('잠시 멈추기'));
    await tester.pumpAndSettle();
    expect(find.text('잠시 멈춤'), findsOneWidget);
    expect(find.text('다시 받기'), findsOneWidget);
  });
}
