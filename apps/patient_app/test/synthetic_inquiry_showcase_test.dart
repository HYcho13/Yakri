import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/l10n/app_localizations.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';

import '../tool/synthetic_inquiry_showcase.dart';

void main() {
  testWidgets('native screens share one synthetic inquiry and keep it across device switches', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SyntheticShowcase(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('문의 보내기'));
    await tester.pumpAndSettle();
    expect(find.text('문의가 접수됐어요'), findsOneWidget);

    final phone = find.byKey(const ValueKey('synthetic-phone-frame'));
    final terminal = find.byKey(const ValueKey('synthetic-terminal-frame'));
    expect(tester.getSize(phone).aspectRatio, closeTo(0.49, 0.02));
    await tester.tap(find.text('동시 시연'));
    await tester.pumpAndSettle();
    expect(tester.getSize(terminal).aspectRatio, closeTo(1.60, 0.02));
    expect(tester.getBottomRight(phone).dx, lessThan(tester.getTopLeft(terminal).dx));

    await tester.tap(find.text('약국 단말기'));
    await tester.pumpAndSettle();
    final receive = find.text('문의 수신 확인');
    await tester.ensureVisible(receive);
    await tester.tap(receive);
    await tester.pumpAndSettle();
    await tester.tap(find.text('보유 확인'));
    await tester.pumpAndSettle();
    final send = find.text('사용자에게 응답 보내기');
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pumpAndSettle();

    await tester.tap(find.text('환자 앱'));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('약국 응답을 확인해 주세요'), findsOneWidget);
    await tester.tap(find.text('시연 초기화'));
    await tester.pumpAndSettle();
    expect(find.text('문의 보내기'), findsOneWidget);
    expect(find.text('약국 응답을 확인해 주세요'), findsNothing);

    await tester.binding.setSurfaceSize(const Size(390, 700));
    await tester.pumpAndSettle();
    expect(find.text('동시 시연'), findsNothing);
    expect(tester.getBottomRight(phone).dx, lessThanOrEqualTo(390));
    expect(tester.getBottomRight(phone).dy, lessThanOrEqualTo(700));
    await tester.tap(find.text('약국 단말기'));
    await tester.pumpAndSettle();
    expect(tester.getBottomRight(terminal).dx, lessThanOrEqualTo(390));
    expect(tester.takeException(), isNull);
  });
}
