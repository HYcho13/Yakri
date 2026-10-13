import 'package:flutter_test/flutter_test.dart';
import 'package:yakri_patient/data/repositories/device_prescription_ocr_repository.dart';

void main() {
  const sanitizer = PrescriptionTextSanitizer();

  test('주소 라벨 없이도 주소와 단위 글자만 있는 행은 약품으로 잡지 않는다', () {
    final result = sanitizer.sanitize([
      '경기도 시흥시 정왕동 123-4',
      '서울특별시 중구 세종대로 110',
      '광주 광산구 첨단로 12',
      '정왕로 35',
      '은행동 100-1',
      '101동 1203호',
      '중앙빌딩 3층',
      'stage building',
      '500mg',
      '타이레놀정 500mg',
      '세파클러캡슐250mg',
      '후시딘연고',
    ]);
    expect(result.medicineNames, ['타이레놀정 500mg', '세파클러캡슐250mg', '후시딘연고']);
    expect(result.redactedLineCount, 7);
  });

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

  test('복용 지시가 한 줄에 붙어도 제품 후보만 남긴다', () {
    final result = sanitizer.sanitize([
      '1. 타이레놀정 500mg 1일 3회 식후',
      '세파클러캡슐 250mg 투약 3일',
      '약품명 함량 용법',
    ]);

    expect(result.medicineNames, ['타이레놀정 500mg', '세파클러캡슐 250mg']);
  });

  test('식별자나 이름이 약품과 같은 줄에 있으면 전체 줄을 버린다', () {
    final result = sanitizer.sanitize([
      '홍길동 타이레놀정 500mg',
      '01012345678 타이레놀정 500mg',
      '환자명 홍길동 세파클러캡슐 250mg',
      '서울의원 타이레놀정 500mg',
      '타이레놀정 500mg',
    ]);

    expect(result.medicineNames, ['타이레놀정 500mg']);
    expect(result.redactedLineCount, 4);
  });

  test('공식 처방전 서식의 개인정보·행정 항목을 후보에서 제외한다', () {
    final result = sanitizer.sanitize([
      '요양기관기호: 12345678',
      '환자 성 명 김가나',
      '전자우편 patient@example.com',
      '처방 의약품의 명칭 및 코드 1회 투약량',
      '오구멘틴정 250mg 1일 3회',
      '본인부담률 구분코드 A',
    ]);

    expect(result.medicineNames, ['오구멘틴정 250mg']);
    expect(result.redactedLineCount, 3);
  });

  test('모의 처방전 표의 제형 없는 약품명만 후보로 남긴다', () {
    final result = sanitizer.sanitize([
      '피보험자 : 이 현 상',
      '성명',
      '이 현 상',
      '주민번호',
      '770705-17842516',
      '김수정',
      '처방 의약품의 명칭',
      '1회',
      '투약량',
      '투여횟수',
      '투약일수',
      '돔페리돈',
      '1',
      '라니티딘',
      '록소프로펜',
      '용법',
      '조제시 참고사항',
      '아침약국',
    ]);

    expect(result.medicineNames, ['돔페리돈', '라니티딘', '록소프로펜']);
    expect(result.medicineNames.join(' '), isNot(contains('이 현 상')));
    expect(result.medicineNames.join(' '), isNot(contains('아침약국')));
    expect(result.medicineNames.join(' '), isNot(contains('김수정')));
    expect(result.redactedLineCount, greaterThanOrEqualTo(3));
  });

  test('가짜 주민번호와 약품명이 한 줄에 있으면 그 줄 전체를 버린다', () {
    final result = sanitizer.sanitize([
      '처방 의약품의 명칭',
      '770705-17842516 타이레놀정',
      '타이레놀정 500mg',
    ]);

    expect(result.medicineNames, ['타이레놀정 500mg']);
    expect(result.redactedLineCount, 1);
  });
}
