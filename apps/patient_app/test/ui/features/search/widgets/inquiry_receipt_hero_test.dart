import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/search/widgets/inquiry_receipt_hero.dart';

void main() {
  testWidgets('Receipt plays once and preserves completed motion across rebuild', (tester) async {
    Future<void> mount(String subtitle) => tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Scaffold(
          body: InquiryReceiptHero(
            key: const ValueKey('receipt'),
            title: '접수 완료',
            subtitle: subtitle,
          ),
        ),
      ),
    );
    await mount('확인 대기');
    expect(tester.widget<Opacity>(find.byKey(const Key('receipt-hero-opacity'))).opacity, 0);
    await tester.pump(const Duration(milliseconds: 200));
    final middle = tester.widget<Opacity>(find.byKey(const Key('receipt-hero-opacity'))).opacity;
    expect(middle, greaterThan(0));
    expect(middle, lessThan(1));
    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(find.byKey(const Key('receipt-hero-opacity'))).opacity, 1);
    await mount('수신 확인');
    expect(tester.widget<Opacity>(find.byKey(const Key('receipt-hero-opacity'))).opacity, 1);
  });
  testWidgets('Reduced motion renders completion immediately', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.dark,
        home: const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: InquiryReceiptHero(title: '접수 완료', subtitle: '확인 대기'),
          ),
        ),
      ),
    );
    expect(tester.widget<Opacity>(find.byKey(const Key('receipt-hero-opacity'))).opacity, 1);
    expect(find.byKey(const Key('receipt-completion-mark')), findsOneWidget);
    await tester.pump();
    expect(tester.widget<Opacity>(find.byKey(const Key('receipt-hero-opacity'))).opacity, 1);
  });
}
