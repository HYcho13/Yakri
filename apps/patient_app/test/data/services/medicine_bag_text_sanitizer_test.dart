import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/device_prescription_ocr_repository.dart';
import 'package:yakri_patient/data/services/medicine_bag_text_sanitizer.dart';

void main() {
  const bag = MedicineBagTextSanitizer();
  const privacyFilter = PrescriptionTextSanitizer();

  test('약봉투의 약 이름만 남기고 복용 지시·개인정보·단위 행을 제외한다', () {
    final result = bag.sanitize(
      [
        '환자명 홍길동',
        '조제약품: 타이레놀정 500mg 1회 1정 1일 3회 식후',
        '2. 약품명 세파클러캡슐 250mg 복용 3일',
        '복용법 1일 3회 식후 30분',
        '1정',
        '행복약국 전화 010-1234-5678',
      ],
      sanitizeBase: privacyFilter.sanitize,
    );

    expect(result.medicineNames, ['타이레놀정 500mg', '세파클러캡슐 250mg']);
    expect(result.redactedLineCount, 2);
    expect(result.medicineNames.join(' '), isNot(contains('홍길동')));
  });

  test('약품명 라벨이 없어도 명확한 제형 이름을 후보로 보낸다', () {
    final result = bag.sanitize(
      ['후시딘연고', '1일 2회', '주소 서울특별시 중구 세종대로 110'],
      sanitizeBase: privacyFilter.sanitize,
    );

    expect(result.medicineNames, ['후시딘연고']);
    expect(result.redactedLineCount, 1);
  });
}
