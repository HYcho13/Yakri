import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/mock_pharmacy_repository.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/features/home/views/home_screen.dart';
import 'package:yakri_patient/ui/features/search/views/medicine_search_screen.dart';

import '../../../support/fakes.dart';

Widget _darkApp(Widget home) => MediaQuery(
  data: const MediaQueryData(platformBrightness: Brightness.dark),
  child: MaterialApp(
    theme: YakriTheme.light,
    darkTheme: YakriTheme.dark,
    themeMode: ThemeMode.system,
    home: home,
  ),
);

void main() {
  testWidgets('홈 화면이 다크에서 오류 없이 그려지고 배경이 어둡다', (tester) async {
    await tester.pumpWidget(
      _darkApp(
        HomeScreen(
          authRepository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    final bg =
        scaffold.backgroundColor ??
        Theme.of(tester.element(find.byType(Scaffold).first)).scaffoldBackgroundColor;
    expect(bg, YakriPalette.dark.canvas);
  });

  testWidgets('검색 화면이 다크에서 오류 없이 그려진다', (tester) async {
    await tester.pumpWidget(
      _darkApp(
        MedicineSearchScreen(
          repository: const MockPharmacyRepository(),
          authRepository: FakeAuthRepository(),
          agreementRepository: FakeAgreementRepository(),
          medicineCatalogRepository: FakeMedicineCatalogRepository(),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('강조 채움 위젯은 채움 글자 토큰을 쓴다', (tester) async {
    // backgroundColor를 textPrimary로 잘못 매핑하면 다크에서 흰 배경 + 흰 글자가 된다.
    await tester.pumpWidget(
      _darkApp(
        Builder(
          builder: (context) => Scaffold(
            body: CircleAvatar(
              backgroundColor: context.palette.fillStrong,
              foregroundColor: context.palette.onFillStrong,
              child: const Text('1'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect(avatar.backgroundColor, YakriPalette.dark.fillStrong);
    expect(avatar.foregroundColor, YakriPalette.dark.onFillStrong);
    expect(avatar.foregroundColor, isNot(avatar.backgroundColor));
  });
}
