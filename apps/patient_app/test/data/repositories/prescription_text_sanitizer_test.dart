import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/device_prescription_ocr_repository.dart';

void main() {
  const sanitizer = PrescriptionTextSanitizer();

  test('민감정보 줄을 제외하고 약품명 후보만 반환한다', () {
    final result = sanitizer.sanitize([
      '환자명 홍길동',
      '주민등록번호 900101-1234567',
      '전화번호 010-1234-5678',
      '1. 타이레놀정 500mg',
      '세파클러캡슐 250mg',
      '1일 3회 식후 30분',
      '주소 서울특별시 어딘가',
    ]);

    expect(result.medicineNames, ['타이레놀정 500mg', '세파클러캡슐 250mg']);
    expect(result.redactedLineCount, 4);
    expect(result.medicineNames.join(' '), isNot(contains('홍길동')));
    expect(result.medicineNames.join(' '), isNot(contains('900101')));
  });

  test('같은 약품을 중복 저장하지 않고 20개로 제한한다', () {
    final result = sanitizer.sanitize([
      '테스트정 1mg',
      '테스트정 1mg',
      for (var index = 2; index <= 25; index++) '테스트$index정 ${index}mg',
    ]);

    expect(result.medicineNames, hasLength(20));
    expect(result.medicineNames.where((name) => name == '테스트정 1mg'), hasLength(1));
  });
}
