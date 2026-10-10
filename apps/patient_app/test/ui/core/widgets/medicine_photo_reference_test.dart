import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/medicine_photo_repository.dart';
import 'package:yakri_patient/domain/models/medicine_photo.dart';
import 'package:yakri_patient/ui/core/widgets/medicine_photo_reference.dart';
import 'package:yakri_patient/ui/core/theme/yakri_theme.dart';

class Repository implements MedicinePhotoRepository {
  @override
  Future<MedicinePhotoIndex> load() async => MedicinePhotoIndex([
    const MedicinePhoto(
      itemSeq: '202000001',
      name: '검증정 500mg',
      manufacturer: '제조사',
      imageUrl: '',
      insuranceCodes: ['123456789'],
    ),
  ]);
}

void main() {
  testWidgets('photo reference sheet scrolls at 320px with large text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: MedicinePhotoReference(name: '검증정', repository: Repository()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('공식 사진 확인'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('OCR name opens separate reference and never claims code match', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: YakriTheme.light,
        home: Scaffold(
          body: MedicinePhotoReference(name: '검증정', repository: Repository()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('공식 보험코드로 연결된 낱알사진'), findsNothing);
    await tester.tap(find.text('공식 사진 확인'));
    await tester.pumpAndSettle();
    expect(find.text('검증정 500mg'), findsOneWidget);
    expect(find.text('제공된 낱알사진 없음'), findsOneWidget);
    expect(find.textContaining('처방전과 제품명·함량·제조사'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
