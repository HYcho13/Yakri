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

  @override
  String get liveMedicineTitle => 'Live Activity에 약품명 표시';

  @override
  String get liveMedicineHint => '잠금 화면과 Dynamic Island에서 다른 사람이 볼 수 있어요. 첫 약품명과 나머지 개수만 표시합니다.';

  @override
  String get liveOldActivityError => '이전 Live Activity를 종료하지 못했어요. 잠금 화면에서 확인해 주세요.';

  @override
  String get liveHideStopped => '화면을 갱신하지 못해 Live Activity를 종료했어요.';

  @override
  String get liveHideFailed => '약품명 숨김을 확인하지 못했어요. Live Activity를 직접 종료해 주세요.';

  @override
  String get liveShowFailed => '약품명 표시를 적용하지 못했어요. 다시 시도해 주세요.';

  @override
  String get inqCleanupError => '문의는 접수됐지만 기기의 재시도 정보를 정리하지 못했어요. 새 문의 전 문의 기록과 설정을 확인해 주세요.';

  @override
  String get inqPhoneError => '전화 앱을 열지 못했어요. 표시된 번호로 직접 확인해 주세요.';

  @override
  String get inqNetworkError => '연결을 확인하고 다시 시도해 주세요.';

  @override
  String get inqTitle => '약국 문의';

  @override
  String get inqSaving => '저장 중…';

  @override
  String get inqSend => '문의 보내기';

  @override
  String get inqChoosePharmacy => '문의할 약국을 선택해 주세요';

  @override
  String get inqReview => '문의 내용을 확인해 주세요';

  @override
  String get inqReviewHint => '약품 정보와 선택한 약국을 확인한 뒤 문의를 보내 주세요.';

  @override
  String get inqCancelledTitle => '문의가 취소됐어요';

  @override
  String get inqResponseTitle => '약국 응답을 확인해 주세요';

  @override
  String get inqExpiredTitle => '문의가 만료됐어요';

  @override
  String get inqReceivedTitle => '문의가 접수됐어요';

  @override
  String get inqQueuedHint => '문의 내용을 안전하게 저장했어요.\n담당자의 확인과 응답을 기다려 주세요.';

  @override
  String get inqStatusHint => '문의 진행 상태와 약품별 응답을 여기서 확인할 수 있어요.';

  @override
  String get inqNearby => '주변 약국';

  @override
  String get inqSelectedPharmacy => '선택한 약국';

  @override
  String get inqLinkedStaff => '연결된 약국 담당자에게 전송';

  @override
  String get inqMedicines => '문의한 약품';

  @override
  String get inqResponseArrived => '담당자의 응답이 도착했어요';

  @override
  String get inqReceiptConfirmed => '수신 확인 완료';

  @override
  String get inqCancelled => '문의를 취소했어요';

  @override
  String get inqAwaitingReceipt => '문의 접수 완료 · 수신 확인 대기';

  @override
  String get inqResponseTime => '응답 시각';

  @override
  String get inqValidTime => '유효 시각';

  @override
  String get inqUnverified => '유효정보 확인 필요';

  @override
  String get inqStale => '응답 만료 · 재확인 필요';

  @override
  String get inqDemoReply => '시연 환경의 자동 생성 응답입니다. 실제 재고 정보가 아닙니다.';

  @override
  String get inqProjectReply => '프로젝트 운영 담당자의 수동 응답입니다. 방문 전 실제 약국에 확인해 주세요.';

  @override
  String get inqDetails => '문의 상세 정보';

  @override
  String get inqNumber => '문의 번호';

  @override
  String get inqHome => '홈으로 돌아가기';

  @override
  String get inqRefresh => '수신 상태 다시 확인';

  @override
  String get inqCancel => '문의 취소';

  @override
  String get inqProjectDisclaimer =>
      '프로젝트 운영 담당자가 문의를 확인합니다.\n수신 확인은 재고·조제 가능 여부를 뜻하지 않아요.\n방문 전 실제 약국에 확인해 주세요.';

  @override
  String get inqResponseAvailable => '원처방약 보유 응답';

  @override
  String get inqResponseConsult => '동일성분 후보 약사 상담 가능';

  @override
  String get inqResponseUnavailable => '보유하지 않음 응답';

  @override
  String get inqResponseUnknown => '확인 필요';

  @override
  String get inqNextActions => '지금 할 수 있는 일';

  @override
  String get inqWaitReceipt => '담당자가 아직 문의를 확인하지 않았어요. 기다리기 어려우면 전화로 직접 확인할 수 있어요.';

  @override
  String get inqWaitResponse => '문의 수신은 확인됐고, 품목별 답변을 기다리고 있어요. 급하면 전화로 직접 확인해 주세요.';

  @override
  String get inqReadyHint => '응답 시각과 품목별 상태를 확인해 주세요. 방문 전에는 약국에 전화로 다시 확인할 수 있어요.';

  @override
  String get inqStaleHint => '답변의 유효시간이 지났어요. 이전 답변을 현재 상태로 사용하지 말고 전화로 다시 확인해 주세요.';

  @override
  String get inqUnverifiedHint => '답변의 유효시간을 확인할 수 없어요. 전화로 다시 확인해 주세요.';

  @override
  String get inqExpiredHint => '문의 유효시간이 지났어요. 전화로 확인하거나 다른 약국을 선택해 새 문의를 보낼 수 있어요.';

  @override
  String get inqCancelledHint => '이 문의는 취소됐어요. 다른 약국을 선택하거나 전화로 직접 확인할 수 있어요.';

  @override
  String get inqUnavailableHint => '문의 상태를 다시 확인해 주세요. 급하면 등록된 전화번호로 직접 확인할 수 있어요.';

  @override
  String get inqJustReceived => '방금 접수한 문의예요.';

  @override
  String get inqCall => '전화로 직접 확인';

  @override
  String get inqNoPhone => '이 약국의 전화번호를 확인할 수 없어요.';

  @override
  String get inqChooseAnother => '다른 약국 선택하기';

  @override
  String get inqChooseAnotherHint => '현재 문의 기록은 남아 있어요. 새 문의는 다른 약국을 직접 선택한 뒤 보내 주세요.';

  @override
  String inqDistanceApprox(int meters) {
    return '약 ${meters}m';
  }

  @override
  String inqElapsedMinutes(int minutes) {
    return '접수 후 $minutes분 경과';
  }

  @override
  String get staffWorkName => '문의 수신 업무';

  @override
  String get staffInbox => '약국 문의함';

  @override
  String get staffAccessCheck => '담당자 권한 확인';

  @override
  String get staffRefreshInbox => '문의함 새로고침';

  @override
  String get staffMenu => '업무 메뉴';

  @override
  String get staffAccountAccess => '내 계정·업무 권한';

  @override
  String get staffSettings => '설정';

  @override
  String get staffPatientMode => '일반 사용자 화면';

  @override
  String get staffSignOut => '로그아웃';

  @override
  String get staffDetails => '문의 상세';

  @override
  String get staffChooseInquiry => '목록에서 문의를 선택해 주세요.';

  @override
  String get staffInventoryImport => '재고 관리 · 가져오기';

  @override
  String get staffIntro => '도착한 문의를 확인하고\n약품별 상태를 전달해 주세요.';

  @override
  String get staffNeedsReply => '응답 필요';

  @override
  String get staffCompleted => '응답 완료';

  @override
  String get staffWorking => '요청 처리 중…';

  @override
  String get staffAutoRefresh => '새 문의 자동 확인 · 5초 주기';

  @override
  String get staffNoNew => '수신 확인 전인 새 문의가 없어요';

  @override
  String get staffForegroundNotice => '이 화면이 열려 있을 때만 새 문의를 확인합니다. 앱을 벗어나면 기기 알림은 제공하지 않습니다.';

  @override
  String get staffConfirm => '확인';

  @override
  String get staffSoundTitle => '이 화면에서 새 문의 소리';

  @override
  String get staffSoundHint => '이 화면이 보일 때만 울려요. 소리는 기기 설정에 따라 다를 수 있어요.';

  @override
  String get staffQueue => '문의 목록';

  @override
  String get staffAll => '전체';

  @override
  String get staffEmptyAll => '아직 도착한 문의가 없어요';

  @override
  String get staffEmptyWaiting => '응답이 필요한 문의가 없어요';

  @override
  String get staffEmptyFilter => '해당 상태의 문의가 없어요';

  @override
  String get staffEmptyAllHint => '사용자가 약품과 약국을 선택해 문의를 보내면\n이곳에서 확인할 수 있어요.';

  @override
  String get staffEmptyFilterHint => '다른 필터에서 문의 내역을 확인해 주세요.';

  @override
  String get staffGuide => '문의 응답 안내';

  @override
  String get staffProjectResponseHint => '프로젝트 운영 담당자의 수동 응답입니다.';

  @override
  String get staffPharmacyResponseHint => '약국이 직접 확인한 시점의 정보로 응답해 주세요.';

  @override
  String get staffVerifyBeforeVisit => '실제 방문·조제 가능 여부는 현장에서 다시 확인해 주세요.';

  @override
  String get staffRetry => '다시 시도';

  @override
  String get staffInboxError => '문의함에 연결하지 못했어요';

  @override
  String get staffAccessRequired => '담당자 업무 권한이 필요해요';

  @override
  String get staffAccessHint => '계정 승인과 연결 상태를 다시 확인해 주세요.';

  @override
  String get staffRecheckApproval => '승인 상태 다시 확인';

  @override
  String get staffNoMedicine => '약품 정보 없음';

  @override
  String get staffNewUnreceived => '새 문의 · 수신 확인 전';

  @override
  String get staffReceivedWaiting => '수신 확인 · 응답 필요';

  @override
  String get staffResponseStale => '응답 만료 · 재확인 필요';

  @override
  String get staffResponseUnverified => '응답 유효정보 확인 필요';

  @override
  String get staffInquiryExpired => '문의 기한 만료';

  @override
  String get staffCancelled => '취소됨';

  @override
  String get staffStatusUnknown => '상태 확인 필요';

  @override
  String get staffIntakeTitle => '문의 접수 중지·재개';

  @override
  String get staffIntakeHint => '관리자만 약국 운영 화면에서 사유를 기록하고 변경할 수 있어요. 변경이 필요하면 관리자에게 요청해 주세요.';

  @override
  String get staffWorkPharmacy => '업무 약국';

  @override
  String get staffPhaseNew => '새 문의';

  @override
  String get staffPhaseWaiting => '응답 대기';

  @override
  String get staffPhaseRecheck => '재확인 필요';

  @override
  String get staffPhaseUnverified => '유효정보 확인 필요';

  @override
  String get staffPhaseExpired => '기한 만료';

  @override
  String get staffOriginDemo => '시연용 자동응답 · 실제 약국 재고 정보가 아닙니다';

  @override
  String get staffOriginManual => '담당자 수동 응답';

  @override
  String get staffOriginUnknown => '응답 출처 확인 불가';

  @override
  String get staffInquiryLabel => '문의';

  @override
  String get staffMedicineLabel => '약품';

  @override
  String get staffDueLabel => '응답 기한';

  @override
  String get staffResponseReadOnly => '전송된 응답입니다. 이 화면에서는 수정하지 않아요.';

  @override
  String get staffReviewBeforeSend => '선택한 응답을 확인한 뒤 전송해 주세요.';

  @override
  String get staffReceive => '문의 수신 확인';

  @override
  String get staffSendResponse => '사용자에게 응답 보내기';

  @override
  String get staffSent => '응답 전송 완료';

  @override
  String get staffInactive => '취소되었거나 만료된 문의입니다.';

  @override
  String get staffChoiceAvailable => '보유 확인';

  @override
  String get staffChoiceOriginal => '원처방약';

  @override
  String get staffChoiceUnavailable => '미보유';

  @override
  String get staffChoiceNone => '해당 약품 없음';

  @override
  String get staffChoiceConsult => '상담 가능';

  @override
  String get staffChoiceConsultHint => '후보 약사 상담';

  @override
  String get staffChoiceCheck => '확인 필요';

  @override
  String get staffChoiceCheckHint => '추가 확인 후 안내';

  @override
  String staffCount(int count) {
    return '$count건';
  }

  @override
  String staffMedicineCount(int count) {
    return '약품 $count개';
  }

  @override
  String staffSelectedProgress(int selected, int total) {
    return '$selected/$total개 품목 상태 선택 · 전체 선택 후 전송';
  }

  @override
  String staffNewCount(int count) {
    return '새 문의 $count건 · 아직 수신 확인 전';
  }

  @override
  String staffArrivalCount(int count) {
    return '새 문의 $count건이 도착했어요';
  }

  @override
  String staffNewCountAccessibility(int count) {
    return '선택한 약국의 수신 확인 전 새 문의 $count건';
  }

  @override
  String staffPharmacyPending(String name, int count) {
    return '$name · 대기 $count건';
  }

  @override
  String get staffRoleDefault => '약국 담당자';

  @override
  String get staffRoleAdmin => '운영자 / 관리자';

  @override
  String get staffRolePharmacist => '약사 · 승인 완료';

  @override
  String get staffRoleOperator => '프로젝트 운영 담당자';

  @override
  String get staffRoleApplicant => '약사 확인 신청자';

  @override
  String get staffRoleUser => '일반 사용자';

  @override
  String get staffPushRestoreError => '기기 알림 설정을 확인하지 못했어요. 연결을 확인해 주세요.';

  @override
  String get staffPushConsentTitle => '기기 알림 사용';

  @override
  String get staffPushConsentBody =>
      '이 기기의 알림 식별자를 Firebase와 YakRi 서버에 등록합니다. 알림에는 약품명이나 개인정보를 표시하지 않습니다. 기기와 서버 설정이 준비된 경우에만 전달됩니다.';

  @override
  String get staffCancel => '취소';

  @override
  String get staffConsentContinue => '동의하고 계속';

  @override
  String get staffPushDenied => '기기 설정에서 약리의 알림을 허용해 주세요.';

  @override
  String get staffPushDisableError => '기기 알림 해제를 완료하지 못했어요. 연결을 확인하고 다시 시도해 주세요.';

  @override
  String get staffPushStatusUnknown => '등록 상태를 확인하지 못했어요. 끄기를 눌러 정리해 주세요.';

  @override
  String get staffPushRegisterError => '기기 알림을 등록하지 못했어요. 권한과 서버 설정을 확인해 주세요.';

  @override
  String get staffOpenSettingsError => '설정을 열지 못했어요. 기기 설정에서 약리 알림을 확인해 주세요.';

  @override
  String get staffAccessNeededError => '담당자 로그인과 업무 승인이 필요해요.';

  @override
  String get staffRefreshError => '문의 갱신에 연결하지 못했어요. 기존 목록을 유지했어요. 다시 시도해 주세요.';

  @override
  String get staffResponseSaved => '응답을 저장했어요.';

  @override
  String get staffAccessChanged => '담당자 업무 권한이 변경됐어요. 다시 확인해 주세요.';

  @override
  String get staffPermissionNetworkError => '권한 확인에 연결하지 못해 작업을 보내지 않았어요. 다시 시도해 주세요.';

  @override
  String get staffActionTimeout => '처리 결과 확인 시간이 초과됐어요. 목록을 갱신해 결과를 확인해 주세요.';

  @override
  String get staffResponseError => '응답을 저장하지 못했어요. 취소·만료 상태를 확인해 주세요.';

  @override
  String get staffSigningOut => '로그아웃 중이에요.';

  @override
  String get staffSignOutError => '로그아웃하지 못했어요. 연결을 확인하고 다시 시도해 주세요.';

  @override
  String get staffPushPreparing => '기기 알림 준비 중';

  @override
  String get staffPushRetryDisable => '기기 알림 해제 다시 시도';

  @override
  String get staffPushDisable => '기기 알림 끄기';

  @override
  String get staffPushEnable => '기기 알림 켜기';

  @override
  String get staffPushPreparingHint => '백그라운드 알림은 서버와 기기 연결을 준비 중이에요.';

  @override
  String get staffPushDisablingHint => '해제가 완료되지 않았어요. 연결 후 다시 시도해 주세요.';

  @override
  String get staffPushUnconfirmedHint => '등록 상태를 확인하지 못했어요. 끄기를 눌러 정리하거나 연결을 확인해 주세요.';

  @override
  String get staffPushEnabledHint => '기기가 등록됐어요. 알림 전달은 서버 연결 상태를 별도로 확인해야 해요.';

  @override
  String get staffPushConsentHint => '기기 등록과 알림 권한은 동의 후 진행해요.';

  @override
  String get staffPushOtherPharmacy => '다른 약국의 알림이 등록되어 있어요. 변경하려면 먼저 기기 알림을 꺼 주세요.';

  @override
  String get staffOpenSettings => '설정 열기';

  @override
  String get staffReceiptSaved => '문의 수신을 확인했어요.';

  @override
  String get staffLiveStopError => '잠금 화면 현황을 끄지 못했어요. 다시 시도해 주세요.';

  @override
  String get staffLiveStartError => '실시간 현황을 시작하지 못했어요. 기기 설정과 iOS 버전을 확인해 주세요.';

  @override
  String get staffLiveTitle => '잠금 화면 업무 현황';

  @override
  String get staffLiveHint =>
      '업무 화면을 보는 동안 최근 목록의 새 문의 수와 마지막 확인 시각을 표시해요. 잠금 중에는 iOS가 허용할 때만 간헐적으로 갱신하며, 즉시 알림이나 갱신을 보장하지 않아요.';

  @override
  String get staffLiveChecking => '기기 지원 확인 중';

  @override
  String get staffLiveTurnOff => '잠금 화면 현황 끄기';

  @override
  String get staffLiveUnavailable => '실시간 현황을 사용할 수 없음';

  @override
  String get staffLiveTurnOn => '잠금 화면 현황 켜기';

  @override
  String get setupLocationTitle => '위치 설정';

  @override
  String get setupLocationNotice => '위치는 주변 약국 거리 계산에만 사용하고 약국에는 전달하지 않아요.';

  @override
  String get setupUseCurrent => '현재 위치 사용';

  @override
  String get setupUseAddress => '주소로 직접 설정';

  @override
  String get setupChooseList => '약국 목록으로 선택';

  @override
  String get setupChangeLocation => '위치 다시 설정';

  @override
  String get setupNearbyTitle => '주변 약국을\n확인해 보세요';

  @override
  String get setupNearby => '주변 약국';

  @override
  String get setupSelectNearby => '주변 약국 선택';

  @override
  String get setupMapNotice => '위치는 거리 계산에만 사용하며 약국·문의에 저장하지 않아요.';

  @override
  String get setupLocating => '현재 위치를 확인하고 있어요';

  @override
  String get setupSetLocation => '주변 약국을 찾을 위치를 설정해 주세요';

  @override
  String get setupRetryPharmacies => '약국 위치 다시 확인';

  @override
  String get homeNearbyTab => '약국 찾기';

  @override
  String get officialMedicineInformationLink => '식약처에서 의약품 정보 확인';

  @override
  String get officialMedicineInformationLinkFailure => '식약처 페이지를 열지 못했어요. 다시 시도해 주세요.';

  @override
  String get homeAskTitle => '약 문의하기';

  @override
  String get homeSearchPlaceholder => '어떤 약을 찾으세요?';

  @override
  String get homePhotoPrivacy => '사진은 기기 안에서만 읽고 지워요';

  @override
  String get homeShortcutsTitle => '약국과 내 기록';

  @override
  String get nearbyShort => '주변 약국';

  @override
  String get nearbyTab => '약국찾기';

  @override
  String get activeInquiryWaiting => '응답을 기다리는 중';

  @override
  String get recordsTab => '내역';

  @override
  String get myInfoTab => '내 정보';
}
