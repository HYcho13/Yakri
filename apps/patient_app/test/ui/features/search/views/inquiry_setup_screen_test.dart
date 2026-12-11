import 'dart:async';

import 'package:yakri_patient/ui/core/widgets/saved_pharmacy_scope.dart';
import 'package:yakri_patient/data/repositories/saved_pharmacy_repository.dart';
import 'package:yakri_patient/data/repositories/demo_inquiry_repository.dart';
import 'package:yakri_patient/domain/models/demo_inquiry.dart';
import 'package:yakri_patient/ui/features/search/widgets/inquiry_confirmation_sheet.dart';
import 'package:yakri_patient/ui/features/search/views/demo_inquiry_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/l10n/app_localizations.dart';
import 'package:yakri_patient/data/repositories/preview_repositories.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/data/repositories/inquiry_repository.dart';
import 'package:yakri_patient/data/repositories/location_repository.dart';
import 'package:yakri_patient/domain/models/inquiry.dart';
import 'package:yakri_patient/domain/models/pharmacy_inquiry_response.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/search/views/inquiry_setup_screen.dart';

import '../../../../support/fakes.dart';

Future<void> openAddress(WidgetTester tester) async {
  final change = find.text('위치 다시 설정');
  await tester.scrollUntilVisible(change, 150);
  await tester.tap(change);
  await tester.pumpAndSettle();
  await tester.tap(find.text('주소로 직접 설정'));
  await tester.pumpAndSettle();
}

Future<void> _mountReview(
  WidgetTester tester,
  _DemoDirectoryRepository repository, {
  List<InquiryMedicineItem>? medicines,
  double scale = 1,
  Locale? locale,
}) async {
  final auth = FakeAuthRepository(signedIn: true);
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: YakriTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: TextButton(
              child: const Text('FLOW-HOME'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => InquirySetupScreen(
                      medicineName: '시험 약품 A',
                      medicineItems:
                          medicines ??
                          [InquiryMedicineItem(displayName: '시험 약품 A', productCode: 'TEST-A')],
                      repository: const MockPharmacyRepository(),
                      authRepository: auth,
                      agreementRepository: FakeAgreementRepository(),
                      inquiryRepository: repository,
                      locationRepository: _PermissionLocationRepository(true),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    ),
  );
  await tester.tap(find.text('FLOW-HOME'));
  await tester.pumpAndSettle();
  final list = find.byKey(const Key('choose-pharmacy-list'));
  await tester.scrollUntilVisible(list, 180);
  await tester.tap(list);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('pharmacy-list-public')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('send-inquiry-button')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('English location controls open the location settings sheet', (tester) async {
    final repository = _DemoDirectoryRepository();
    await _mountReview(tester, repository, locale: const Locale('en'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final change = find.text('Change location');
    await tester.ensureVisible(change);
    await tester.tap(change);
    await tester.pumpAndSettle();
    expect(find.text('Location settings'), findsOneWidget);
    expect(find.text('Use current location'), findsOneWidget);
    expect(find.text('Set an address'), findsOneWidget);
  });
  testWidgets('back closes final review without sending and retains selection', (tester) async {
    final repository = _DemoDirectoryRepository();
    await _mountReview(tester, repository);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(repository.sends, 0);
    expect(find.byType(InquiryConfirmationSheet), findsNothing);
    final submit = find.byKey(const Key('send-inquiry-button'));
    await tester.ensureVisible(submit);
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
  });

  testWidgets('failed count on location reset preserves selected pharmacy', (tester) async {
    final repository = _DemoDirectoryRepository();
    await _mountReview(tester, repository);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    repository.failCounts = true;
    await tester.scrollUntilVisible(find.text('위치 다시 설정'), -150);
    await tester.tap(find.text('위치 다시 설정'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('현재 위치 사용'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('inquiry-location-error')), findsOneWidget);
    final submit = find.byKey(const Key('send-inquiry-button'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.byType(InquiryConfirmationSheet), findsOneWidget);
    expect(repository.sends, 0);
  });

  testWidgets('failed location reset shows error and retains address alternative', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    final location = _FailsOnLocationReset();
    await tester.pumpWidget(
      MaterialApp(
        home: InquirySetupScreen.browse(
          repository: const MockPharmacyRepository(),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          locationRepository: location,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('위치 다시 설정'), 150);
    await tester.tap(find.text('위치 다시 설정'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('현재 위치 사용'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('inquiry-location-error')), findsOneWidget);
    await tester.ensureVisible(find.text('위치 다시 설정'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('위치 다시 설정'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(BottomSheet), matching: find.text('주소로 직접 설정')),
      findsOneWidget,
    );
  });
  testWidgets('unverified product stays blocked and does not request location', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    final location = _FirstPermissionLocation();
    await tester.pumpWidget(
      MaterialApp(
        home: InquirySetupScreen(
          medicineName: '확인 안 된 이름',
          repository: const MockPharmacyRepository(),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          locationRepository: location,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(location.locationCalls, 0);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('confirm-inquiry-medicine-button')))
          .onPressed,
      isNull,
    );
  });
  testWidgets('first permission denial stays on map and provides explicit address alternative', (
    tester,
  ) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    final location = _DeniedFirstLocation();
    await tester.pumpWidget(
      MaterialApp(
        home: InquirySetupScreen(
          medicineName: '시험 약품',
          medicineItems: [InquiryMedicineItem(displayName: '시험 약품', productCode: 'TEST')],
          repository: const MockPharmacyRepository(),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          locationRepository: location,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(location.locationCalls, 1);
    expect(find.text('주변 약국 찾기'), findsOneWidget);
    expect(find.text('위치 사용 안내'), findsNothing);
    final address = find.byKey(const Key('use-inquiry-address-button'));
    await tester.scrollUntilVisible(address, 120);
    await tester.tap(address);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('inquiry-address-field')), '역삼동');
    await tester.tap(find.byKey(const Key('confirm-inquiry-address-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('location-result-0')));
    await tester.pumpAndSettle();
    expect(location.locationCalls, 1);
    expect(find.byKey(const Key('inquiry-radius-stage')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final dismissByDrag in [false, true]) {
    testWidgets(
      'review sheet dismiss ${dismissByDrag ? 'drag' : 'barrier'} sends nothing and retains pharmacy',
      (tester) async {
        final repository = _DemoDirectoryRepository();
        await _mountReview(tester, repository);
        expect(find.byType(InquiryConfirmationSheet), findsOneWidget);
        expect(repository.sends, 0);
        if (dismissByDrag) {
          final rect = tester.getRect(find.byType(BottomSheet));
          await tester.dragFrom(Offset(rect.center.dx, rect.top + 12), const Offset(0, 700));
        } else {
          await tester.tapAt(const Offset(15, 15));
        }
        await tester.pumpAndSettle();
        expect(find.byType(InquiryConfirmationSheet), findsNothing);
        expect(repository.sends, 0);
        final submit = find.byKey(const Key('send-inquiry-button'));
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets(
    'multiple verified products are sent once and a late success survives back attempts',
    (tester) async {
      final repository = _DemoDirectoryRepository()..pending = Completer<DemoInquiry>();
      await _mountReview(
        tester,
        repository,
        medicines: [
          InquiryMedicineItem(displayName: '시험 약품 A 10mg', productCode: 'TEST-A'),
          InquiryMedicineItem(displayName: '시험 약품 B 20mg', productCode: 'TEST-B'),
        ],
      );
      final confirm = tester
          .widget<FilledButton>(find.byKey(const Key('confirm-inquiry-send')))
          .onPressed!;
      confirm();
      confirm();
      await tester.pump();
      await tester.pump(const Duration(seconds: 13));
      expect(repository.sends, 1);
      expect(repository.sentDraft!.medicineItems, hasLength(2));
      expect(find.byKey(const Key('inquiry-send-delayed')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(InquirySetupScreen), findsOneWidget);
      expect(find.byType(DemoInquiryScreen), findsNothing);
      repository.pending!.complete(repository.row('queued'));
      await tester.pumpAndSettle();
      expect(repository.sends, 1);
      expect(
        tester.widget<DemoInquiryScreen>(find.byType(DemoInquiryScreen)).initialRecord,
        isNotNull,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('FLOW-HOME'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('large text review sheet remains scrollable and does not overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _mountReview(
      tester,
      _DemoDirectoryRepository(),
      scale: 2,
      medicines: [
        InquiryMedicineItem(displayName: '아주 긴 시험 약품 A 성분 10mg 제형 확인', productCode: 'A'),
        InquiryMedicineItem(displayName: '아주 긴 시험 약품 B 성분 20mg 제형 확인', productCode: 'B'),
      ],
    );
    expect(find.byType(InquiryConfirmationSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('지도에서 다시 확인'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'failed send keeps the selected pharmacy and requires a new explicit confirmation for retry',
    (tester) async {
      final repository = _DemoDirectoryRepository()..fail = true;
      await _mountReview(tester, repository);
      await tester.tap(find.byKey(const Key('confirm-inquiry-send')));
      await tester.pumpAndSettle();
      expect(repository.sends, 1);
      expect(find.byKey(const Key('inquiry-send-error')), findsOneWidget);
      expect(find.byType(DemoInquiryScreen), findsNothing);
      final submit = find.byKey(const Key('send-inquiry-button'));
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
      repository.fail = false;
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.byType(InquiryConfirmationSheet), findsOneWidget);
      expect(repository.sends, 1);
      await tester.tap(find.byKey(const Key('confirm-inquiry-send')));
      await tester.pumpAndSettle();
      expect(repository.sends, 2);
      expect(repository.target, 'public');
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('saved visible pharmacy restores selection and can be cleared', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    final saved = _SavedPharmacyFake();
    await tester.pumpWidget(
      SavedPharmacyScope(
        repository: saved,
        child: MaterialApp(
          home: InquirySetupScreen.browse(
            repository: const MockPharmacyRepository(),
            authRepository: auth,
            agreementRepository: FakeAgreementRepository(),
            inquiryRepository: _DemoDirectoryRepository(),
            locationRepository: _PermissionLocationRepository(true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final clear = find.byKey(const Key('clear-saved-pharmacy'));
    await tester.scrollUntilVisible(clear, 180);
    await tester.pumpAndSettle();
    expect(find.text('단골 약국 · 선택 갱신'), findsOneWidget);
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(saved.saved, isNull);
    expect(find.byKey(const Key('save-selected-pharmacy')), findsNothing);
  });

  testWidgets('first-use nearby entry requests OS location through repository once', (
    tester,
  ) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    final location = _FirstPermissionLocation();
    await tester.pumpWidget(
      MaterialApp(
        home: InquirySetupScreen.browse(
          repository: const MockPharmacyRepository(),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          locationRepository: location,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(location.locationCalls, 1);
    expect(find.text('위치 사용 안내'), findsNothing);
  });
  testWidgets('back from permitted nearby map exits instead of showing consent again', (
    tester,
  ) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => InquirySetupScreen.browse(
                  repository: const MockPharmacyRepository(),
                  authRepository: auth,
                  agreementRepository: FakeAgreementRepository(),
                  locationRepository: _PermissionLocationRepository(true),
                ),
              ),
            ),
            child: const Text('open-nearby'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open-nearby'));
    await tester.pumpAndSettle();
    expect(find.text('위치 사용 안내'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('open-nearby'), findsOneWidget);
    expect(find.text('위치 사용 안내'), findsNothing);
  });

  for (final config in [
    (false, const Size(390, 844), 1.0),
    (false, const Size(430, 932), 1.0),
    (false, const Size(320, 740), 2.0),
    (true, const Size(320, 740), 2.0),
  ]) {
    final (reduced, size, scale) = config;
    testWidgets(
      'Directory choice scrolls without reverse correction at $size scale=$scale reduced=$reduced',
      (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final auth = FakeAuthRepository(signedIn: true);
        addTearDown(auth.dispose);
        final repository = _DemoDirectoryRepository();
        await tester.pumpWidget(
          MaterialApp(
            theme: YakriTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(disableAnimations: reduced, textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: InquirySetupScreen(
              medicineName: '테스트정',
              medicineItems: [InquiryMedicineItem(displayName: '테스트정', productCode: 'TEST-CODE')],
              repository: const MockPharmacyRepository(),
              authRepository: auth,
              agreementRepository: FakeAgreementRepository(),
              inquiryRepository: repository,
              locationRepository: _PermissionLocationRepository(true),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text('위치 정보 없는 약국 1곳 확인'), 200);
        await tester.tap(find.text('위치 정보 없는 약국 1곳 확인'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('공개 약국'));
        await tester.pump();
        final scroll = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(const Key('pharmacy-range-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        final offsets = <double>[scroll.position.pixels];
        for (var frame = 0; frame < 30; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          offsets.add(scroll.position.pixels);
        }
        await tester.pumpAndSettle();
        offsets.add(scroll.position.pixels);
        for (var frame = 1; frame < offsets.length; frame++) {
          expect(
            offsets[frame],
            greaterThanOrEqualTo(offsets[frame - 1] - .01),
            reason: 'Automatic scroll must not overshoot and move back',
          );
        }
        expect(
          scroll.position.pixels,
          lessThan(scroll.position.maxScrollExtent),
          reason: 'Reveal the CTA instead of reaching the page end',
        );
        final settled = scroll.position.pixels;
        await tester.pump(const Duration(seconds: 1));
        expect(scroll.position.pixels, closeTo(settled, .01));
        final submit = find.byKey(const Key('send-inquiry-button'));
        expect(
          tester.getRect(submit).bottom,
          lessThanOrEqualTo(tester.view.physicalSize.height / tester.view.devicePixelRatio),
        );
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(find.byType(InquiryConfirmationSheet), findsOneWidget);
        expect(repository.target, isNull);
        expect(find.text('문의할 약국을 선택해 주세요'), findsNothing);
        await tester.tap(find.text('문의 보내기'));
        await tester.pumpAndSettle();
        expect(repository.target, 'public');
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  for (final allowed in [true, false]) {
    testWidgets('Existing location permission $allowed controls repeated explanation', (
      tester,
    ) async {
      final auth = FakeAuthRepository(signedIn: true);
      addTearDown(auth.dispose);
      final location = _PermissionLocationRepository(allowed);
      await tester.pumpWidget(
        MaterialApp(
          theme: YakriTheme.light,
          home: InquirySetupScreen(
            medicineName: '테스트정',
            medicineItems: [InquiryMedicineItem(displayName: '테스트정', productCode: 'TEST-CODE')],
            repository: const MockPharmacyRepository(),
            authRepository: auth,
            agreementRepository: FakeAgreementRepository(),
            inquiryRepository: _DirectoryInquiryRepository(),
            locationRepository: location,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('위치 사용 안내'), findsNothing);
      expect(find.byKey(const Key('inquiry-radius-stage')), findsOneWidget);
      expect(location.locationCalls, 1);
    });
  }

  testWidgets('browse starts at map and never counts or sends inquiries', (tester) async {
    final repository = _DirectoryInquiryRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: InquirySetupScreen.browse(
          repository: const MockPharmacyRepository(),
          authRepository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
          inquiryRepository: repository,
          locationRepository: const _FakeLocationRepository(),
        ),
      ),
    );
    expect(find.byKey(const Key('confirm-inquiry-medicine-button')), findsNothing);
    await tester.pumpAndSettle();
    expect(repository.requestedRadii, isEmpty);
    await tester.scrollUntilVisible(find.text('주변 약국 위치 1곳 · 최대 50곳'), 150);
    expect(find.byKey(const Key('send-inquiry-button')), findsNothing);
    expect(find.textContaining('앱 문의 가입 약국'), findsNothing);
    await tester.scrollUntilVisible(find.text('위치 다시 설정'), 150);
    await tester.tap(find.text('위치 다시 설정'));
    await tester.pumpAndSettle();
    expect(find.text('위치 설정'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('zero members do not hide public pharmacy directory or enable inquiries', (
    tester,
  ) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: InquirySetupScreen(
          medicineName: '테스트정',
          medicineItems: [InquiryMedicineItem(displayName: '테스트정', productCode: 'TEST-CODE')],
          repository: const MockPharmacyRepository(),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          inquiryRepository: _DirectoryInquiryRepository(),
          locationRepository: _FakeLocationRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.text('주변 약국 찾기'), findsOneWidget);
    final publicHeader = find.text('주변 약국 위치 1곳 · 최대 50곳');
    await tester.scrollUntilVisible(publicHeader, 150);
    expect(publicHeader, findsOneWidget);
    expect(tester.widget<Slider>(find.byKey(const Key('inquiry-radius-slider'))).divisions, 2);
    expect(find.text('문의 0곳'), findsNothing);
    final button = find.byKey(const Key('send-inquiry-button'));
    await tester.scrollUntilVisible(button, 150);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(find.text('등록 운영시간 기준 영업 중'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('address sheet closes safely before location stage changes', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: InquirySetupScreen(
          medicineName: '타이레놀정 500mg',
          medicineItems: [
            InquiryMedicineItem(displayName: '타이레놀정 500mg', productCode: 'TEST-CODE'),
          ],
          repository: const MockPharmacyRepository(delay: Duration.zero),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          locationRepository: const _FakeLocationRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await openAddress(tester);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('inquiry-address-field')), '역삼동');
    await tester.tap(find.byKey(const Key('confirm-inquiry-address-button')));
    await tester.pumpAndSettle();
    expect(find.text('서울특별시 강남구 역삼동 · 주소'), findsOneWidget);
    await tester.tap(find.byKey(const Key('location-result-0')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('주변 약국 찾기'), findsOneWidget);
  });

  testWidgets('same-name district requires explicit region selection', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: InquirySetupScreen(
          medicineName: '테스트정',
          medicineItems: [InquiryMedicineItem(displayName: '테스트정', productCode: 'TEST-CODE')],
          repository: const MockPharmacyRepository(delay: Duration.zero),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          locationRepository: const _FakeLocationRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await openAddress(tester);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('inquiry-address-field')), '은행동');
    await tester.tap(find.byKey(const Key('confirm-inquiry-address-button')));
    await tester.pumpAndSettle();
    expect(find.text('경기도 성남시 중원구 은행동 · 주소'), findsOneWidget);
    expect(find.text('경기도 시흥시 은행동 · 주소'), findsOneWidget);
    expect(find.text('주변 약국 찾기'), findsOneWidget);
    await tester.tap(find.byKey(const Key('location-result-1')));
    await tester.pumpAndSettle();
    expect(find.text('주변 약국 찾기'), findsOneWidget);
  });

  testWidgets('station name search offers a place result for explicit selection', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: InquirySetupScreen(
          medicineName: '테스트정',
          medicineItems: [InquiryMedicineItem(displayName: '테스트정', productCode: 'TEST-CODE')],
          repository: const MockPharmacyRepository(delay: Duration.zero),
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          locationRepository: const _FakeLocationRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await openAddress(tester);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('inquiry-address-field')), '시흥대야역');
    await tester.tap(find.byKey(const Key('confirm-inquiry-address-button')));
    await tester.pumpAndSettle();
    expect(find.text('시흥대야역 서해선'), findsOneWidget);
    expect(find.text('경기 시흥시 서해안로 지하 1670 · 지하철역'), findsOneWidget);
    await tester.tap(find.byKey(const Key('location-result-0')));
    await tester.pumpAndSettle();
    expect(find.text('주변 약국 찾기'), findsOneWidget);
  });

  testWidgets('verified products skip duplicate medicine/location pages and retain radius choice', (
    tester,
  ) async {
    final authRepository = FakeAuthRepository(signedIn: true);
    addTearDown(authRepository.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: InquirySetupScreen(
          medicineName: '타이레놀정 500mg',
          medicineItems: [
            InquiryMedicineItem(displayName: '타이레놀정 500mg', productCode: 'TEST-CODE'),
          ],
          repository: const MockPharmacyRepository(delay: Duration.zero),
          authRepository: authRepository,
          agreementRepository: FakeAgreementRepository(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('이 약으로\n문의할까요?'), findsNothing);
    expect(find.byKey(const Key('inquiry-radius-stage')), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('주변 약국을 찾으려면\n위치가 필요해요'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('문의 가능 약국 5곳'), findsOneWidget);

    tester.widget<Slider>(find.byKey(const Key('inquiry-radius-slider'))).onChanged!(2000);
    await tester.pumpAndSettle();
    expect(find.text('문의 가능 약국 9곳'), findsOneWidget);
    expect(find.text('9곳에 한 번에 문의하기'), findsOneWidget);
  });

  testWidgets('zero-pharmacy state explains recovery and disables submission', (
    tester,
  ) async {
    final authRepository = FakeAuthRepository(signedIn: true);
    addTearDown(authRepository.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: InquirySetupScreen(
          medicineName: '테스트정',
          medicineItems: [InquiryMedicineItem(displayName: '테스트정', productCode: 'TEST-CODE')],
          repository: const MockPharmacyRepository(delay: Duration.zero),
          authRepository: authRepository,
          agreementRepository: FakeAgreementRepository(),
          participantCounts: const {1000: 0, 2000: 3, 3000: 8},
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    expect(find.textContaining('이 반경의 앱 문의 가입 약국: 0곳'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('send-inquiry-button')), 100);
    final button = tester.widget<FilledButton>(
      find.byKey(const Key('send-inquiry-button')),
    );
    expect(button.onPressed, isNull);

    tester.widget<Slider>(find.byKey(const Key('inquiry-radius-slider'))).onChanged!(2000);
    await tester.pumpAndSettle();
    final enabledButton = tester.widget<FilledButton>(
      find.byKey(const Key('send-inquiry-button')),
    );
    expect(enabledButton.onPressed, isNotNull);
  });

  testWidgets('setup screens support 320px width and 2x text scaling', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final authRepository = FakeAuthRepository(signedIn: true);
    addTearDown(authRepository.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: InquirySetupScreen(
            medicineName: '아주 긴 테스트 의약품 이름 정 500밀리그램',
            medicineItems: [
              InquiryMedicineItem(
                displayName: '아주 긴 테스트 의약품 이름 정 500밀리그램',
                productCode: 'TEST-CODE',
              ),
            ],
            repository: const MockPharmacyRepository(delay: Duration.zero),
            authRepository: authRepository,
            agreementRepository: FakeAgreementRepository(),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('send-inquiry-button')), 300);
    expect(tester.takeException(), isNull);
  });

  testWidgets('실제 위치 흐름은 서버에서 받은 반경별 참여 약국 수를 표시한다', (tester) async {
    final authRepository = FakeAuthRepository(signedIn: true);
    addTearDown(authRepository.dispose);
    final inquiryRepository = _CountingInquiryRepository();

    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: InquirySetupScreen(
          medicineName: '테스트정 5mg',
          medicineItems: [InquiryMedicineItem(displayName: '테스트정 5mg', productCode: 'TEST-CODE')],
          repository: const MockPharmacyRepository(delay: Duration.zero),
          authRepository: authRepository,
          agreementRepository: FakeAgreementRepository(),
          inquiryRepository: inquiryRepository,
          locationRepository: const _FakeLocationRepository(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    expect(inquiryRepository.requestedRadii, [1000, 2000, 3000]);
    expect(find.text('문의 가능 약국 2곳'), findsOneWidget);
    tester.widget<Slider>(find.byKey(const Key('inquiry-radius-slider'))).onChanged!(3000);
    await tester.pumpAndSettle();
    expect(find.text('문의 가능 약국 6곳'), findsOneWidget);
  });

  testWidgets('둘러보기 모드는 고른 위치 주변에 예시 약국 목록을 보여준다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: InquirySetupScreen.browse(
          repository: const MockPharmacyRepository(),
          authRepository: FakeAuthRepository(signedIn: true),
          agreementRepository: FakeAgreementRepository(),
          locationRepository: const _FakeLocationRepository(),
          directoryRepository: const PreviewPharmacyDirectoryRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (find.text('현재 위치 사용').evaluate().isNotEmpty) {
      await tester.tap(find.text('현재 위치 사용'));
      await tester.pumpAndSettle();
    }
    expect(find.text('주변 약국 4곳'), findsOneWidget);
    expect(find.text('약국 위치 연결이 필요해요'), findsNothing);
    // 예시 목록에는 실제 공공데이터 출처 문구를 쓰지 않는다.
    expect(find.text('예시 위치 · 둘러보기용 가상 약국'), findsOneWidget);
    expect(find.text('공공데이터 위치 · 방문 전 전화 확인'), findsNothing);
    expect(find.textContaining('건강보험심사평가원'), findsNothing);
    expect(find.textContaining('둘러보기용 예시 약국이에요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeLocationRepository implements LocationRepository {
  const _FakeLocationRepository();

  @override
  Future<EphemeralLocation> currentLocation() async =>
      const EphemeralLocation(latitude: 37.5, longitude: 127.0);

  @override
  Future<List<LocationSearchResult>> searchPlaces(String query) async => query == '시흥대야역'
      ? [
          const LocationSearchResult(
            name: '시흥대야역 서해선',
            address: '경기 시흥시 서해안로 지하 1670',
            category: '지하철역',
            location: EphemeralLocation(latitude: 37.4503, longitude: 126.7949),
          ),
        ]
      : query == '은행동'
      ? [
          const LocationSearchResult(
            name: '은행동',
            address: '경기도 성남시 중원구 은행동',
            category: '주소',
            location: EphemeralLocation(latitude: 37.46, longitude: 127.16),
          ),
          const LocationSearchResult(
            name: '은행동',
            address: '경기도 시흥시 은행동',
            category: '주소',
            location: EphemeralLocation(latitude: 37.43, longitude: 126.80),
          ),
        ]
      : [
          const LocationSearchResult(
            name: '역삼동',
            address: '서울특별시 강남구 역삼동',
            category: '주소',
            location: EphemeralLocation(latitude: 37.5, longitude: 127.0),
          ),
        ];

  @override
  Future<EphemeralLocation> locationFromAddress(String address) async =>
      const EphemeralLocation(latitude: 37.5, longitude: 127.0);

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}
}

class _CountingInquiryRepository implements InquiryRepository {
  final List<int> requestedRadii = [];

  @override
  Future<int> countNearbyParticipatingPharmacies({
    required EphemeralLocation location,
    required int radiusMeters,
  }) async {
    requestedRadii.add(radiusMeters);
    return radiusMeters ~/ 500;
  }

  @override
  Future<InquiryRecord> cancelInquiry(String inquiryId) => throw UnimplementedError();

  @override
  Future<InquiryRecord> createInquiry(InquiryDraft draft) => throw UnimplementedError();

  @override
  Future<List<PharmacyInquiryResponse>> fetchResponses(String inquiryId) async => const [];
}

class _DirectoryInquiryRepository extends _CountingInquiryRepository
    implements PharmacyDirectoryRepository {
  @override
  Future<int> countNearbyParticipatingPharmacies({
    required EphemeralLocation location,
    required int radiusMeters,
  }) async {
    requestedRadii.add(radiusMeters);
    return 0;
  }

  @override
  Future<List<InquiryPharmacy>> fetchNearbyDirectory({
    required EphemeralLocation location,
    required int radiusMeters,
  }) async => [
    const InquiryPharmacy(
      id: 'public',
      displayName: '공개 약국',
      address: '공개 주소',
      distanceMeters: 120,
    ),
  ];
}

class _PermissionLocationRepository extends _FakeLocationRepository
    implements LocationPermissionReader {
  _PermissionLocationRepository(this.allowed);
  final bool allowed;
  int locationCalls = 0;
  @override
  Future<bool> hasLocationPermission() async => allowed;
  @override
  Future<EphemeralLocation> currentLocation() {
    locationCalls++;
    return super.currentLocation();
  }
}

class _DemoDirectoryRepository extends _DirectoryInquiryRepository
    implements DemoInquiryRepository {
  String? target;
  int sends = 0;
  bool fail = false;
  bool failCounts = false;
  InquiryDraft? sentDraft;
  Completer<DemoInquiry>? pending;
  @override
  Future<int> countNearbyParticipatingPharmacies({
    required EphemeralLocation location,
    required int radiusMeters,
  }) async {
    if (failCounts) throw const InquiryRepositoryException('약국 수를 확인하지 못했어요.');
    return 1;
  }

  DemoInquiry row(String status) =>
      DemoInquiry(id: 'test', pharmacyName: '공개 약국', status: status, expiresAt: DateTime(2099));
  @override
  Future<DemoInquiry> sendDemo(InquiryDraft draft, String pharmacyId) async {
    target = pharmacyId;
    sends++;
    sentDraft = draft;
    if (fail) throw const InquiryRepositoryException('현재 약국은 문의 접수가 중지되어 있어요.');
    return pending != null ? await pending!.future : row('queued');
  }

  @override
  Future<DemoInquiry> fetchDemo(String id) async => row('received');
  @override
  Future<DemoInquiry> cancelDemo(String id) async => row('cancelled');
}

class _FirstPermissionLocation extends _PermissionLocationRepository
    implements LocationPermissionPromptReader {
  _FirstPermissionLocation() : super(false);
  @override
  Future<bool> needsLocationPermissionPrompt() async => true;
}

class _SavedPharmacyFake implements SavedPharmacyRepository {
  SavedPharmacy? saved = const SavedPharmacy(id: 'public', name: '공개 약국');
  @override
  Future<SavedPharmacy?> load() async => saved;
  @override
  Future<void> save(SavedPharmacy pharmacy) async {
    saved = pharmacy;
  }

  @override
  Future<void> clear() async {
    saved = null;
  }
}

class _DeniedFirstLocation extends _FirstPermissionLocation {
  @override
  Future<EphemeralLocation> currentLocation() async {
    locationCalls++;
    throw const LocationRepositoryException(
      LocationFailureReason.denied,
      '위치 권한을 허용하지 않았어요. 주소로 설정할 수 있어요.',
    );
  }
}

class _FailsOnLocationReset extends _PermissionLocationRepository {
  _FailsOnLocationReset() : super(true);

  @override
  Future<EphemeralLocation> currentLocation() async {
    if (locationCalls > 0) {
      throw const LocationRepositoryException(LocationFailureReason.denied, '위치를 확인할 수 없어요.');
    }
    return super.currentLocation();
  }
}
