// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appName => '약리';

  @override
  String get settings => '설정';

  @override
  String get appLanguage => '앱 언어';

  @override
  String get languageSystem => '기기 설정 따르기';

  @override
  String get languageKo => '한국어';

  @override
  String get languageEn => 'English';

  @override
  String get languageDescription => '앱에서 사용할 언어를 선택하세요. 다음 실행에도 선택이 유지돼요.';

  @override
  String get languageScope => '약품명과 공식 문서는 원문을 유지합니다. 일부 화면은 아직 한국어로 표시돼요.';

  @override
  String get languageSaveFailed => '언어 설정을 저장하지 못했어요. 다시 시도해 주세요.';

  @override
  String get settingsDescription => '계정과 앱의 사용 환경을 관리하세요.';

  @override
  String get myAccount => '내 계정';

  @override
  String get login => '로그인';

  @override
  String get appUsage => '앱 사용';

  @override
  String get locationPermission => '위치 권한 설정';

  @override
  String get locationPermissionHint => '기기 설정에서 위치 권한 변경';

  @override
  String get consentHistory => '동의 내역 보기 / 철회';

  @override
  String get consentError => '동의 상태를 불러오지 못했어요';

  @override
  String get consentAccepted => '동의 완료';

  @override
  String get consentPending => '동의 전';

  @override
  String get policies => '정보 및 정책';

  @override
  String get terms => '서비스 이용약관';

  @override
  String get privacy => '개인정보 처리방침';

  @override
  String get privacyPrinciples => '개인정보 처리 원칙';

  @override
  String get privacyHint => '수집·이용·보관 범위';

  @override
  String get serviceBoundaries => '이 앱이 하지 않는 것';

  @override
  String get serviceScopeHint => '서비스 범위 확인';

  @override
  String get dataManagement => '데이터 관리';

  @override
  String get deleteAllData => '내 데이터 전체 삭제';

  @override
  String get deleteAllHint => '계정과 저장된 데이터를 영구 삭제';

  @override
  String get medicalBoundary => 'Yakri는 약을 추천하거나 조제 가능 여부를 확정하지 않습니다. 최종 판단은 현장 약사에게 있습니다.';

  @override
  String get greeting => '안녕하세요';

  @override
  String get homeEyebrow => '필요한 순간, 빠르게';

  @override
  String get homeTitle => '오늘 찾는 약이\n있으신가요?';

  @override
  String get searchByName => '약품명으로 찾기';

  @override
  String get searchByNameHint => '이름을 입력해 약품을 확인하세요';

  @override
  String get searchPrescription => '처방전·약봉투 사진으로 찾기';

  @override
  String get nearbyPharmacies => '주변 약국 빠르게 찾기';

  @override
  String get myActivity => '내 활동';

  @override
  String get shortcuts => '바로가기';

  @override
  String get savedMedicines => '복용 중인 약';

  @override
  String get savedMedicinesHint => '저장한 약품';

  @override
  String get inquiryHistory => '문의 기록';

  @override
  String get inquiryHistoryHint => '약국 응답 확인';

  @override
  String get homeTab => '홈';

  @override
  String get searchTab => '검색';

  @override
  String get historyTab => '기록';

  @override
  String get splashTagline => '약을 찾는 길을 잇다';

  @override
  String greetingNamed(String name) {
    return '$name님, 안녕하세요';
  }
}
