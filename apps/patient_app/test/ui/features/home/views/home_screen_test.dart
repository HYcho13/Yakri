import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/symptom_search_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_mark.dart';
import 'package:yakri_patient/ui/features/home/views/home_screen.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';

import '../../../../support/fakes.dart';

class DelayedProfileAuth extends FakeAuthRepository {
  DelayedProfileAuth() : super(signedIn: true);
  final nickname = Completer<String>();
  @override
  Future<String> fetchDisplayName() => nickname.future;
}

void main() {
  testWidgets('opens mobile guide and wellness collections from the home screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = FakeAuthRepository();
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: HomeScreen(
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
          symptomSearchRepository: const UnavailableSymptomSearchRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final guide = find.byKey(const Key('home-yakri-guide'));
    await tester.ensureVisible(guide);
    await tester.tap(guide);
    await tester.pumpAndSettle();
    expect(find.text('약리 길잡이'), findsOneWidget);
    expect(find.byKey(const Key('yakri-guide-input')), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, '약품 찾기'));
    await tester.pumpAndSettle();
    final search = find.text('약품 검색 열기');
    await tester.ensureVisible(search);
    await tester.tap(search);
    await tester.pumpAndSettle();
    expect(find.byType(MedicineSearchScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    final wellness = find.byKey(const Key('home-wellness-products'));
    await tester.ensureVisible(wellness);
    await tester.tap(wellness);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, '피부케어'));
    await tester.tap(find.widgetWithText(ChoiceChip, '피부케어'));
    await tester.pumpAndSettle();
    expect(find.text('에너지젤'), findsNothing);
    final prescription = find.text('처방받은 약 찾아보기');
    await tester.scrollUntilVisible(prescription, 120);
    await tester.tap(prescription);
    await tester.pumpAndSettle();
    expect(find.byType(MedicineSearchScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'nearby entry opens map with location actions without medicine or symptom selection',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: YakriTheme.light,
          home: HomeScreen(
            authRepository: FakeAuthRepository(),
            agreementRepository: FakeAgreementRepository(),
            medicineCatalogRepository: FakeMedicineCatalogRepository(),
            symptomSearchRepository: const UnavailableSymptomSearchRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('통증·해열'), findsNothing);
      expect(find.byKey(const Key('symptom-search-button')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('nearby-pharmacies-button')));
      await tester.tap(find.byKey(const Key('nearby-pharmacies-button')));
      await tester.pumpAndSettle();
      expect(find.text('주변 약국 찾기'), findsOneWidget);
      expect(find.text('위치 사용 안내'), findsNothing);
      expect(find.byKey(const Key('allow-inquiry-location-button')), findsOneWidget);
      expect(find.byKey(const Key('confirm-inquiry-medicine-button')), findsNothing);
      expect(find.text('두통'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('nearby-pharmacies-button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('delayed nickname keeps home content at the same position', (tester) async {
    final auth = DelayedProfileAuth();
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: HomeScreen(
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
        ),
      ),
    );
    expect(find.text('안녕하세요'), findsOneWidget);
    final before = tester.getTopLeft(find.byKey(const Key('home-promo-banner')));
    auth.nickname.complete('아주 긴 닉네임을 설정한 사용자');
    await tester.pump();
    expect(find.text('아주 긴 닉네임을 설정한 사용자님, 안녕하세요'), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(const Key('home-promo-banner'))), before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home nearby navigation tab opens safely with large text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: HomeScreen(
            authRepository: FakeAuthRepository(),
            agreementRepository: FakeAgreementRepository(),
            medicineCatalogRepository: FakeMedicineCatalogRepository(),
            symptomSearchRepository: const UnavailableSymptomSearchRepository(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-nearby-tab')));
    await tester.pumpAndSettle();
    expect(find.text('주변 약국 찾기'), findsOneWidget);
    expect(find.text('위치 사용 안내'), findsNothing);
    expect(find.byKey(const Key('allow-inquiry-location-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('both search actions use the same card colors in light and dark themes', (
    tester,
  ) async {
    for (final theme in [YakriTheme.light, YakriTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          themeAnimationDuration: Duration.zero,
          home: HomeScreen(
            authRepository: FakeAuthRepository(),
            agreementRepository: FakeAgreementRepository(),
            medicineCatalogRepository: FakeMedicineCatalogRepository(),
          ),
        ),
      );
      await tester.pump();

      final searchSurface = tester.widget<Material>(find.byKey(const Key('direct-search-surface')));
      final scanSurface = tester.widget<Material>(
        find.byKey(const Key('prescription-search-surface')),
      );
      expect(scanSurface.color, searchSurface.color);

      // 두 진입점 모두 테두리 없는 회색 채움 행이다.
      expect(searchSurface.color, (theme.extension<YakriPalette>()!).surfaceMuted);
      expect(searchSurface.shape, isNull);
    }
  });

  testWidgets('home dashboard leads with search and keeps quick navigation below content', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: HomeScreen(
          authRepository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
        ),
      ),
    );
    await tester.pump();

    final search = find.byKey(const Key('direct-search-button'));
    final scan = find.byKey(const Key('prescription-search-button'));
    final saved = find.byKey(const Key('saved-medicines-button'));
    final settings = find.byKey(const Key('home-settings-button'));
    expect(tester.getTopLeft(search).dy, lessThan(tester.getTopLeft(scan).dy));
    expect(tester.getTopLeft(scan).dy, lessThan(tester.getTopLeft(saved).dy));
    expect(find.ancestor(of: settings, matching: find.byType(ListView)), findsNothing);

    await tester.pumpAndSettle();
    await tester.tap(search);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('medicine-name-field')), findsOneWidget);
  });

  testWidgets('shortcut card follows the ask card with a fixed gap on a tall phone', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: HomeScreen(
          authRepository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
        ),
      ),
    );
    await tester.pump();

    await tester.pumpAndSettle();
    // 약 문의하기 → 단골 약국 → 상황별 카테고리 → 약국과 내 기록 순서로 12px 간격을 둔다.
    final cards = find.byType(YakriSectionCard);
    expect(cards, findsNWidgets(4));
    for (var i = 1; i < 4; i++) {
      final gap = tester.getTopLeft(cards.at(i)).dy - tester.getBottomLeft(cards.at(i - 1)).dy;
      expect(gap, closeTo(12, 1));
    }
    expect(find.byKey(const Key('regular-pharmacy-empty')), findsOneWidget);
    expect(find.text('상황별로 찾아보기'), findsOneWidget);
    expect(find.text('약국과 내 기록'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'home screen scrolls to every primary action at 320px width and 2x text scale without overflow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: YakriTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: HomeScreen(
              authRepository: FakeAuthRepository(),
              agreementRepository: FakeAgreementRepository(),
              medicineCatalogRepository: FakeMedicineCatalogRepository(),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final scrollable = find.byType(Scrollable).first;
      for (final key in const [
        Key('prescription-search-button'),
        Key('direct-search-button'),
      ]) {
        await tester.scrollUntilVisible(
          find.byKey(key),
          80,
          scrollable: scrollable,
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(key), findsOneWidget);
      }
    },
  );
}
