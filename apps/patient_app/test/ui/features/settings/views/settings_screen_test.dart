import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/saved_medicine_repository.dart';
import 'package:yakri_patient/domain/models/saved_medicine.dart';
import 'package:yakri_patient/ui/features/settings/views/settings_screen.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';

import '../../../../support/fakes.dart';

void main() {
  testWidgets('설정에서 독립 계정 화면을 열고 로그아웃한 뒤 상태를 갱신한다', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: SettingsScreen(
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settings-account-entry')));
    await tester.pumpAndSettle();
    expect(find.text('연결된 계정'), findsOneWidget);
    expect(find.text(FakeAuthRepository.testUser.email), findsOneWidget);

    await tester.tap(find.byKey(const Key('account-auth-action')));
    await tester.pumpAndSettle();
    expect(auth.currentUser, isNull);
    expect(find.text('로그인하고 기록 확인하기'), findsOneWidget);
  });

  testWidgets('설정과 계정 화면은 320px 폭과 2배 글자에서도 넘치지 않는다', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = FakeAuthRepository(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: SettingsScreen(
            authRepository: auth,
            agreementRepository: FakeAgreementRepository(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('settings-account-entry')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('연결된 계정'), findsOneWidget);
  });

  testWidgets('설정에서 본인 확인 뒤 계정과 기기 데이터를 삭제한다', (tester) async {
    final auth = FakeAuthRepository(signedIn: true);
    final savedMedicines = _FakeSavedMedicineRepository();
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          authRepository: auth,
          agreementRepository: FakeAgreementRepository(),
          savedMedicineRepository: savedMedicines,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -320));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이 앱이 하지 않는 것'));
    await tester.pumpAndSettle();
    expect(find.text('Yakri가 하지 않는 것'), findsOneWidget);
    expect(find.textContaining('가격 비교, 결제, 배송'), findsOneWidget);
    Navigator.of(tester.element(find.text('Yakri가 하지 않는 것'))).pop();
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -160));
    await tester.pumpAndSettle();
    await tester.tap(find.text('내 데이터 전체 삭제'));
    await tester.pumpAndSettle();
    expect(find.text('정말 삭제할까요?'), findsOneWidget);
    expect(find.textContaining('영구 삭제됩니다'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('delete-account-submit'))).onPressed,
      isNull,
    );

    await tester.enterText(find.byKey(const Key('delete-account-password')), 'password');
    await tester.tap(find.byKey(const Key('delete-account-confirmation')));
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('delete-account-submit'))).onPressed,
      isNotNull,
    );
    await tester.tap(find.byKey(const Key('delete-account-submit')));
    await tester.pumpAndSettle();

    expect(auth.deleteAccountCount, 1);
    expect(auth.deletedWithPassword, 'password');
    expect(savedMedicines.cleared, isTrue);
  });
}

class _FakeSavedMedicineRepository implements SavedMedicineRepository {
  bool cleared = false;

  @override
  Future<List<SavedMedicine>> fetchAll() async => const [];

  @override
  Future<void> saveAll(List<SavedMedicine> medicines) async {
    cleared = medicines.isEmpty;
  }
}
