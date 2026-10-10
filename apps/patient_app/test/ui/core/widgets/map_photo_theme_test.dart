import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/ui/core/theme/yakri_palette.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';
import 'package:yakri_patient/ui/core/widgets/yakri_map_tiles.dart';
import 'package:yakri_patient/ui/core/widgets/medicine_photo_reference.dart';
import 'package:yakri_patient/ui/features/search/widgets/pharmacy_map_pin.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'map and photo surfaces follow ${dark ? 'dark' : 'light'} theme with independent pin styling',
      (tester) async {
        final palette = dark ? YakriPalette.dark : YakriPalette.light;
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? YakriTheme.dark : YakriTheme.light,
            home: Scaffold(
              body: Column(
                children: [
                  const SizedBox(
                    height: 20,
                    child: YakriMapTiles(child: ColoredBox(color: Colors.white)),
                  ),
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: PharmacyMapPin(label: '약국', onTap: () {}),
                  ),
                  const MedicinePhotoImage(url: '', label: '약', height: 100),
                ],
              ),
            ),
          ),
        );
        expect(
          find.descendant(of: find.byType(PharmacyMapPin), matching: find.byType(IconButton)),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(MedicinePhotoImage),
            matching: find.byType(ColorFiltered),
          ),
          findsNothing,
        );
        final photoContainer = tester.widget<Container>(
          find
              .descendant(of: find.byType(MedicinePhotoImage), matching: find.byType(Container))
              .first,
        );
        expect((photoContainer.decoration! as BoxDecoration).color, palette.surfaceMuted);
        expect(
          find.descendant(of: find.byType(YakriMapTiles), matching: find.byType(ColorFiltered)),
          dark ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
