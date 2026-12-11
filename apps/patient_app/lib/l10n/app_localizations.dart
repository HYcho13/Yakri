import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ko.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('ko')];

  /// No description provided for @appName.
  ///
  /// In ko, this message translates to:
  /// **'약리'**
  String get appName;

  /// No description provided for @settings.
  ///
  /// In ko, this message translates to:
  /// **'설정'**
  String get settings;

  /// No description provided for @appLanguage.
  ///
  /// In ko, this message translates to:
  /// **'앱 언어'**
  String get appLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In ko, this message translates to:
  /// **'기기 설정 따르기'**
  String get languageSystem;

  /// No description provided for @languageKo.
  ///
  /// In ko, this message translates to:
  /// **'한국어'**
  String get languageKo;

  /// No description provided for @languageEn.
  ///
  /// In ko, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @languageDescription.
  ///
  /// In ko, this message translates to:
  /// **'앱에서 사용할 언어를 선택하세요. 다음 실행에도 선택이 유지돼요.'**
  String get languageDescription;

  /// No description provided for @languageScope.
  ///
  /// In ko, this message translates to:
  /// **'약품명과 공식 문서는 원문을 유지합니다. 일부 화면은 아직 한국어로 표시돼요.'**
  String get languageScope;

  /// No description provided for @languageSaveFailed.
  ///
  /// In ko, this message translates to:
  /// **'언어 설정을 저장하지 못했어요. 다시 시도해 주세요.'**
  String get languageSaveFailed;

  /// No description provided for @settingsDescription.
  ///
  /// In ko, this message translates to:
  /// **'계정과 앱의 사용 환경을 관리하세요.'**
  String get settingsDescription;

  /// No description provided for @myAccount.
  ///
  /// In ko, this message translates to:
  /// **'내 계정'**
  String get myAccount;

  /// No description provided for @login.
  ///
  /// In ko, this message translates to:
  /// **'로그인'**
  String get login;

  /// No description provided for @appUsage.
  ///
  /// In ko, this message translates to:
  /// **'앱 사용'**
  String get appUsage;

  /// No description provided for @locationPermission.
  ///
  /// In ko, this message translates to:
  /// **'위치 권한 설정'**
  String get locationPermission;

  /// No description provided for @locationPermissionHint.
  ///
  /// In ko, this message translates to:
  /// **'기기 설정에서 위치 권한 변경'**
  String get locationPermissionHint;

  /// No description provided for @consentHistory.
  ///
  /// In ko, this message translates to:
  /// **'동의 내역 보기 / 철회'**
  String get consentHistory;

  /// No description provided for @consentError.
  ///
  /// In ko, this message translates to:
  /// **'동의 상태를 불러오지 못했어요'**
  String get consentError;

  /// No description provided for @consentAccepted.
  ///
  /// In ko, this message translates to:
  /// **'동의 완료'**
  String get consentAccepted;

  /// No description provided for @consentPending.
  ///
  /// In ko, this message translates to:
  /// **'동의 전'**
  String get consentPending;

  /// No description provided for @policies.
  ///
  /// In ko, this message translates to:
  /// **'정보 및 정책'**
  String get policies;

  /// No description provided for @terms.
  ///
  /// In ko, this message translates to:
  /// **'서비스 이용약관'**
  String get terms;

  /// No description provided for @privacy.
  ///
  /// In ko, this message translates to:
  /// **'개인정보 처리방침'**
  String get privacy;

  /// No description provided for @privacyPrinciples.
  ///
  /// In ko, this message translates to:
  /// **'개인정보 처리 원칙'**
  String get privacyPrinciples;

  /// No description provided for @privacyHint.
  ///
  /// In ko, this message translates to:
  /// **'수집·이용·보관 범위'**
  String get privacyHint;

  /// No description provided for @serviceBoundaries.
  ///
  /// In ko, this message translates to:
  /// **'이 앱이 하지 않는 것'**
  String get serviceBoundaries;

  /// No description provided for @serviceScopeHint.
  ///
  /// In ko, this message translates to:
  /// **'서비스 범위 확인'**
  String get serviceScopeHint;

  /// No description provided for @dataManagement.
  ///
  /// In ko, this message translates to:
  /// **'데이터 관리'**
  String get dataManagement;

  /// No description provided for @deleteAllData.
  ///
  /// In ko, this message translates to:
  /// **'내 데이터 전체 삭제'**
  String get deleteAllData;

  /// No description provided for @deleteAllHint.
  ///
  /// In ko, this message translates to:
  /// **'계정과 저장된 데이터를 영구 삭제'**
  String get deleteAllHint;

  /// No description provided for @medicalBoundary.
  ///
  /// In ko, this message translates to:
  /// **'Yakri는 약을 추천하거나 조제 가능 여부를 확정하지 않습니다. 최종 판단은 현장 약사에게 있습니다.'**
  String get medicalBoundary;

  /// No description provided for @greeting.
  ///
  /// In ko, this message translates to:
  /// **'안녕하세요'**
  String get greeting;

  /// No description provided for @homeEyebrow.
  ///
  /// In ko, this message translates to:
  /// **'필요한 순간, 빠르게'**
  String get homeEyebrow;

  /// No description provided for @homeTitle.
  ///
  /// In ko, this message translates to:
  /// **'오늘 찾는 약이\n있으신가요?'**
  String get homeTitle;

  /// No description provided for @searchByName.
  ///
  /// In ko, this message translates to:
  /// **'약품명으로 찾기'**
  String get searchByName;

  /// No description provided for @searchByNameHint.
  ///
  /// In ko, this message translates to:
  /// **'이름을 입력해 약품을 확인하세요'**
  String get searchByNameHint;

  /// No description provided for @searchPrescription.
  ///
  /// In ko, this message translates to:
  /// **'처방전·약봉투 사진으로 찾기'**
  String get searchPrescription;

  /// No description provided for @nearbyPharmacies.
  ///
  /// In ko, this message translates to:
  /// **'주변 약국 빠르게 찾기'**
  String get nearbyPharmacies;

  /// No description provided for @myActivity.
  ///
  /// In ko, this message translates to:
  /// **'내 활동'**
  String get myActivity;

  /// No description provided for @shortcuts.
  ///
  /// In ko, this message translates to:
  /// **'바로가기'**
  String get shortcuts;

  /// No description provided for @savedMedicines.
  ///
  /// In ko, this message translates to:
  /// **'복용 중인 약'**
  String get savedMedicines;

  /// No description provided for @savedMedicinesHint.
  ///
  /// In ko, this message translates to:
  /// **'저장한 약품'**
  String get savedMedicinesHint;

  /// No description provided for @inquiryHistory.
  ///
  /// In ko, this message translates to:
  /// **'문의 기록'**
  String get inquiryHistory;

  /// No description provided for @inquiryHistoryHint.
  ///
  /// In ko, this message translates to:
  /// **'약국 응답 확인'**
  String get inquiryHistoryHint;

  /// No description provided for @homeTab.
  ///
  /// In ko, this message translates to:
  /// **'홈'**
  String get homeTab;

  /// No description provided for @searchTab.
  ///
  /// In ko, this message translates to:
  /// **'검색'**
  String get searchTab;

  /// No description provided for @historyTab.
  ///
  /// In ko, this message translates to:
  /// **'기록'**
  String get historyTab;

  /// No description provided for @splashTagline.
  ///
  /// In ko, this message translates to:
  /// **'약을 찾는 길을 잇다'**
  String get splashTagline;

  /// No description provided for @greetingNamed.
  ///
  /// In ko, this message translates to:
  /// **'{name}님, 안녕하세요'**
  String greetingNamed(String name);

  /// No description provided for @liveMedicineTitle.
  ///
  /// In ko, this message translates to:
  /// **'Live Activity에 약품명 표시'**
  String get liveMedicineTitle;

  /// No description provided for @liveMedicineHint.
  ///
  /// In ko, this message translates to:
  /// **'잠금 화면과 Dynamic Island에서 다른 사람이 볼 수 있어요. 첫 약품명과 나머지 개수만 표시합니다.'**
  String get liveMedicineHint;

  /// No description provided for @liveOldActivityError.
  ///
  /// In ko, this message translates to:
  /// **'이전 Live Activity를 종료하지 못했어요. 잠금 화면에서 확인해 주세요.'**
  String get liveOldActivityError;

  /// No description provided for @liveHideStopped.
  ///
  /// In ko, this message translates to:
  /// **'화면을 갱신하지 못해 Live Activity를 종료했어요.'**
  String get liveHideStopped;

  /// No description provided for @liveHideFailed.
  ///
  /// In ko, this message translates to:
  /// **'약품명 숨김을 확인하지 못했어요. Live Activity를 직접 종료해 주세요.'**
  String get liveHideFailed;

  /// No description provided for @liveShowFailed.
  ///
  /// In ko, this message translates to:
  /// **'약품명 표시를 적용하지 못했어요. 다시 시도해 주세요.'**
  String get liveShowFailed;

  /// No description provided for @inqCleanupError.
  ///
  /// In ko, this message translates to:
  /// **'문의는 접수됐지만 기기의 재시도 정보를 정리하지 못했어요. 새 문의 전 문의 기록과 설정을 확인해 주세요.'**
  String get inqCleanupError;

  /// No description provided for @inqPhoneError.
  ///
  /// In ko, this message translates to:
  /// **'전화 앱을 열지 못했어요. 표시된 번호로 직접 확인해 주세요.'**
  String get inqPhoneError;

  /// No description provided for @inqNetworkError.
  ///
  /// In ko, this message translates to:
  /// **'연결을 확인하고 다시 시도해 주세요.'**
  String get inqNetworkError;

  /// No description provided for @inqTitle.
  ///
  /// In ko, this message translates to:
  /// **'약국 문의'**
  String get inqTitle;

  /// No description provided for @inqSaving.
  ///
  /// In ko, this message translates to:
  /// **'저장 중…'**
  String get inqSaving;

  /// No description provided for @inqSend.
  ///
  /// In ko, this message translates to:
  /// **'문의 보내기'**
  String get inqSend;

  /// No description provided for @inqChoosePharmacy.
  ///
  /// In ko, this message translates to:
  /// **'문의할 약국을 선택해 주세요'**
  String get inqChoosePharmacy;

  /// No description provided for @inqReview.
  ///
  /// In ko, this message translates to:
  /// **'문의 내용을 확인해 주세요'**
  String get inqReview;

  /// No description provided for @inqReviewHint.
  ///
  /// In ko, this message translates to:
  /// **'약품 정보와 선택한 약국을 확인한 뒤 문의를 보내 주세요.'**
  String get inqReviewHint;

  /// No description provided for @inqCancelledTitle.
  ///
  /// In ko, this message translates to:
  /// **'문의가 취소됐어요'**
  String get inqCancelledTitle;

  /// No description provided for @inqResponseTitle.
  ///
  /// In ko, this message translates to:
  /// **'약국 응답을 확인해 주세요'**
  String get inqResponseTitle;

  /// No description provided for @inqExpiredTitle.
  ///
  /// In ko, this message translates to:
  /// **'문의가 만료됐어요'**
  String get inqExpiredTitle;

  /// No description provided for @inqReceivedTitle.
  ///
  /// In ko, this message translates to:
  /// **'문의가 접수됐어요'**
  String get inqReceivedTitle;

  /// No description provided for @inqQueuedHint.
  ///
  /// In ko, this message translates to:
  /// **'문의 내용을 안전하게 저장했어요.\n담당자의 확인과 응답을 기다려 주세요.'**
  String get inqQueuedHint;

  /// No description provided for @inqStatusHint.
  ///
  /// In ko, this message translates to:
  /// **'문의 진행 상태와 약품별 응답을 여기서 확인할 수 있어요.'**
  String get inqStatusHint;

  /// No description provided for @inqNearby.
  ///
  /// In ko, this message translates to:
  /// **'주변 약국'**
  String get inqNearby;

  /// No description provided for @inqSelectedPharmacy.
  ///
  /// In ko, this message translates to:
  /// **'선택한 약국'**
  String get inqSelectedPharmacy;

  /// No description provided for @inqLinkedStaff.
  ///
  /// In ko, this message translates to:
  /// **'연결된 약국 담당자에게 전송'**
  String get inqLinkedStaff;

  /// No description provided for @inqMedicines.
  ///
  /// In ko, this message translates to:
  /// **'문의한 약품'**
  String get inqMedicines;

  /// No description provided for @inqResponseArrived.
  ///
  /// In ko, this message translates to:
  /// **'담당자의 응답이 도착했어요'**
  String get inqResponseArrived;

  /// No description provided for @inqReceiptConfirmed.
  ///
  /// In ko, this message translates to:
  /// **'수신 확인 완료'**
  String get inqReceiptConfirmed;

  /// No description provided for @inqCancelled.
  ///
  /// In ko, this message translates to:
  /// **'문의를 취소했어요'**
  String get inqCancelled;

  /// No description provided for @inqAwaitingReceipt.
  ///
  /// In ko, this message translates to:
  /// **'문의 접수 완료 · 수신 확인 대기'**
  String get inqAwaitingReceipt;

  /// No description provided for @inqResponseTime.
  ///
  /// In ko, this message translates to:
  /// **'응답 시각'**
  String get inqResponseTime;

  /// No description provided for @inqValidTime.
  ///
  /// In ko, this message translates to:
  /// **'유효 시각'**
  String get inqValidTime;

  /// No description provided for @inqUnverified.
  ///
  /// In ko, this message translates to:
  /// **'유효정보 확인 필요'**
  String get inqUnverified;

  /// No description provided for @inqStale.
  ///
  /// In ko, this message translates to:
  /// **'응답 만료 · 재확인 필요'**
  String get inqStale;

  /// No description provided for @inqDemoReply.
  ///
  /// In ko, this message translates to:
  /// **'시연 환경의 자동 생성 응답입니다. 실제 재고 정보가 아닙니다.'**
  String get inqDemoReply;

  /// No description provided for @inqProjectReply.
  ///
  /// In ko, this message translates to:
  /// **'프로젝트 운영 담당자의 수동 응답입니다. 방문 전 실제 약국에 확인해 주세요.'**
  String get inqProjectReply;

  /// No description provided for @inqDetails.
  ///
  /// In ko, this message translates to:
  /// **'문의 상세 정보'**
  String get inqDetails;

  /// No description provided for @inqNumber.
  ///
  /// In ko, this message translates to:
  /// **'문의 번호'**
  String get inqNumber;

  /// No description provided for @inqHome.
  ///
  /// In ko, this message translates to:
  /// **'홈으로 돌아가기'**
  String get inqHome;

  /// No description provided for @inqRefresh.
  ///
  /// In ko, this message translates to:
  /// **'수신 상태 다시 확인'**
  String get inqRefresh;

  /// No description provided for @inqCancel.
  ///
  /// In ko, this message translates to:
  /// **'문의 취소'**
  String get inqCancel;

  /// No description provided for @inqProjectDisclaimer.
  ///
  /// In ko, this message translates to:
  /// **'프로젝트 운영 담당자가 문의를 확인합니다.\n수신 확인은 재고·조제 가능 여부를 뜻하지 않아요.\n방문 전 실제 약국에 확인해 주세요.'**
  String get inqProjectDisclaimer;

  /// No description provided for @inqResponseAvailable.
  ///
  /// In ko, this message translates to:
  /// **'원처방약 보유 응답'**
  String get inqResponseAvailable;

  /// No description provided for @inqResponseConsult.
  ///
  /// In ko, this message translates to:
  /// **'동일성분 후보 약사 상담 가능'**
  String get inqResponseConsult;

  /// No description provided for @inqResponseUnavailable.
  ///
  /// In ko, this message translates to:
  /// **'보유하지 않음 응답'**
  String get inqResponseUnavailable;

  /// No description provided for @inqResponseUnknown.
  ///
  /// In ko, this message translates to:
  /// **'확인 필요'**
  String get inqResponseUnknown;

  /// No description provided for @inqNextActions.
  ///
  /// In ko, this message translates to:
  /// **'지금 할 수 있는 일'**
  String get inqNextActions;

  /// No description provided for @inqWaitReceipt.
  ///
  /// In ko, this message translates to:
  /// **'담당자가 아직 문의를 확인하지 않았어요. 기다리기 어려우면 전화로 직접 확인할 수 있어요.'**
  String get inqWaitReceipt;

  /// No description provided for @inqWaitResponse.
  ///
  /// In ko, this message translates to:
  /// **'문의 수신은 확인됐고, 품목별 답변을 기다리고 있어요. 급하면 전화로 직접 확인해 주세요.'**
  String get inqWaitResponse;

  /// No description provided for @inqReadyHint.
  ///
  /// In ko, this message translates to:
  /// **'응답 시각과 품목별 상태를 확인해 주세요. 방문 전에는 약국에 전화로 다시 확인할 수 있어요.'**
  String get inqReadyHint;

  /// No description provided for @inqStaleHint.
  ///
  /// In ko, this message translates to:
  /// **'답변의 유효시간이 지났어요. 이전 답변을 현재 상태로 사용하지 말고 전화로 다시 확인해 주세요.'**
  String get inqStaleHint;

  /// No description provided for @inqUnverifiedHint.
  ///
  /// In ko, this message translates to:
  /// **'답변의 유효시간을 확인할 수 없어요. 전화로 다시 확인해 주세요.'**
  String get inqUnverifiedHint;

  /// No description provided for @inqExpiredHint.
  ///
  /// In ko, this message translates to:
  /// **'문의 유효시간이 지났어요. 전화로 확인하거나 다른 약국을 선택해 새 문의를 보낼 수 있어요.'**
  String get inqExpiredHint;

  /// No description provided for @inqCancelledHint.
  ///
  /// In ko, this message translates to:
  /// **'이 문의는 취소됐어요. 다른 약국을 선택하거나 전화로 직접 확인할 수 있어요.'**
  String get inqCancelledHint;

  /// No description provided for @inqUnavailableHint.
  ///
  /// In ko, this message translates to:
  /// **'문의 상태를 다시 확인해 주세요. 급하면 등록된 전화번호로 직접 확인할 수 있어요.'**
  String get inqUnavailableHint;

  /// No description provided for @inqJustReceived.
  ///
  /// In ko, this message translates to:
  /// **'방금 접수한 문의예요.'**
  String get inqJustReceived;

  /// No description provided for @inqCall.
  ///
  /// In ko, this message translates to:
  /// **'전화로 직접 확인'**
  String get inqCall;

  /// No description provided for @inqNoPhone.
  ///
  /// In ko, this message translates to:
  /// **'이 약국의 전화번호를 확인할 수 없어요.'**
  String get inqNoPhone;

  /// No description provided for @inqChooseAnother.
  ///
  /// In ko, this message translates to:
  /// **'다른 약국 선택하기'**
  String get inqChooseAnother;

  /// No description provided for @inqChooseAnotherHint.
  ///
  /// In ko, this message translates to:
  /// **'현재 문의 기록은 남아 있어요. 새 문의는 다른 약국을 직접 선택한 뒤 보내 주세요.'**
  String get inqChooseAnotherHint;

  /// No description provided for @inqDistanceApprox.
  ///
  /// In ko, this message translates to:
  /// **'약 {meters}m'**
  String inqDistanceApprox(int meters);

  /// No description provided for @inqElapsedMinutes.
  ///
  /// In ko, this message translates to:
  /// **'접수 후 {minutes}분 경과'**
  String inqElapsedMinutes(int minutes);

  /// No description provided for @staffWorkName.
  ///
  /// In ko, this message translates to:
  /// **'문의 수신 업무'**
  String get staffWorkName;

  /// No description provided for @staffInbox.
  ///
  /// In ko, this message translates to:
  /// **'약국 문의함'**
  String get staffInbox;

  /// No description provided for @staffAccessCheck.
  ///
  /// In ko, this message translates to:
  /// **'담당자 권한 확인'**
  String get staffAccessCheck;

  /// No description provided for @staffRefreshInbox.
  ///
  /// In ko, this message translates to:
  /// **'문의함 새로고침'**
  String get staffRefreshInbox;

  /// No description provided for @staffMenu.
  ///
  /// In ko, this message translates to:
  /// **'업무 메뉴'**
  String get staffMenu;

  /// No description provided for @staffAccountAccess.
  ///
  /// In ko, this message translates to:
  /// **'내 계정·업무 권한'**
  String get staffAccountAccess;

  /// No description provided for @staffSettings.
  ///
  /// In ko, this message translates to:
  /// **'설정'**
  String get staffSettings;

  /// No description provided for @staffPatientMode.
  ///
  /// In ko, this message translates to:
  /// **'일반 사용자 화면'**
  String get staffPatientMode;

  /// No description provided for @staffSignOut.
  ///
  /// In ko, this message translates to:
  /// **'로그아웃'**
  String get staffSignOut;

  /// No description provided for @staffDetails.
  ///
  /// In ko, this message translates to:
  /// **'문의 상세'**
  String get staffDetails;

  /// No description provided for @staffChooseInquiry.
  ///
  /// In ko, this message translates to:
  /// **'목록에서 문의를 선택해 주세요.'**
  String get staffChooseInquiry;

  /// No description provided for @staffInventoryImport.
  ///
  /// In ko, this message translates to:
  /// **'재고 관리 · 가져오기'**
  String get staffInventoryImport;

  /// No description provided for @staffIntro.
  ///
  /// In ko, this message translates to:
  /// **'도착한 문의를 확인하고\n약품별 상태를 전달해 주세요.'**
  String get staffIntro;

  /// No description provided for @staffNeedsReply.
  ///
  /// In ko, this message translates to:
  /// **'응답 필요'**
  String get staffNeedsReply;

  /// No description provided for @staffCompleted.
  ///
  /// In ko, this message translates to:
  /// **'응답 완료'**
  String get staffCompleted;

  /// No description provided for @staffWorking.
  ///
  /// In ko, this message translates to:
  /// **'요청 처리 중…'**
  String get staffWorking;

  /// No description provided for @staffAutoRefresh.
  ///
  /// In ko, this message translates to:
  /// **'새 문의 자동 확인 · 5초 주기'**
  String get staffAutoRefresh;

  /// No description provided for @staffNoNew.
  ///
  /// In ko, this message translates to:
  /// **'수신 확인 전인 새 문의가 없어요'**
  String get staffNoNew;

  /// No description provided for @staffForegroundNotice.
  ///
  /// In ko, this message translates to:
  /// **'이 화면이 열려 있을 때만 새 문의를 확인합니다. 앱을 벗어나면 기기 알림은 제공하지 않습니다.'**
  String get staffForegroundNotice;

  /// No description provided for @staffConfirm.
  ///
  /// In ko, this message translates to:
  /// **'확인'**
  String get staffConfirm;

  /// No description provided for @staffSoundTitle.
  ///
  /// In ko, this message translates to:
  /// **'이 화면에서 새 문의 소리'**
  String get staffSoundTitle;

  /// No description provided for @staffSoundHint.
  ///
  /// In ko, this message translates to:
  /// **'이 화면이 보일 때만 울려요. 소리는 기기 설정에 따라 다를 수 있어요.'**
  String get staffSoundHint;

  /// No description provided for @staffQueue.
  ///
  /// In ko, this message translates to:
  /// **'문의 목록'**
  String get staffQueue;

  /// No description provided for @staffAll.
  ///
  /// In ko, this message translates to:
  /// **'전체'**
  String get staffAll;

  /// No description provided for @staffEmptyAll.
  ///
  /// In ko, this message translates to:
  /// **'아직 도착한 문의가 없어요'**
  String get staffEmptyAll;

  /// No description provided for @staffEmptyWaiting.
  ///
  /// In ko, this message translates to:
  /// **'응답이 필요한 문의가 없어요'**
  String get staffEmptyWaiting;

  /// No description provided for @staffEmptyFilter.
  ///
  /// In ko, this message translates to:
  /// **'해당 상태의 문의가 없어요'**
  String get staffEmptyFilter;

  /// No description provided for @staffEmptyAllHint.
  ///
  /// In ko, this message translates to:
  /// **'사용자가 약품과 약국을 선택해 문의를 보내면\n이곳에서 확인할 수 있어요.'**
  String get staffEmptyAllHint;

  /// No description provided for @staffEmptyFilterHint.
  ///
  /// In ko, this message translates to:
  /// **'다른 필터에서 문의 내역을 확인해 주세요.'**
  String get staffEmptyFilterHint;

  /// No description provided for @staffGuide.
  ///
  /// In ko, this message translates to:
  /// **'문의 응답 안내'**
  String get staffGuide;

  /// No description provided for @staffProjectResponseHint.
  ///
  /// In ko, this message translates to:
  /// **'프로젝트 운영 담당자의 수동 응답입니다.'**
  String get staffProjectResponseHint;

  /// No description provided for @staffPharmacyResponseHint.
  ///
  /// In ko, this message translates to:
  /// **'약국이 직접 확인한 시점의 정보로 응답해 주세요.'**
  String get staffPharmacyResponseHint;

  /// No description provided for @staffVerifyBeforeVisit.
  ///
  /// In ko, this message translates to:
  /// **'실제 방문·조제 가능 여부는 현장에서 다시 확인해 주세요.'**
  String get staffVerifyBeforeVisit;

  /// No description provided for @staffRetry.
  ///
  /// In ko, this message translates to:
  /// **'다시 시도'**
  String get staffRetry;

  /// No description provided for @staffInboxError.
  ///
  /// In ko, this message translates to:
  /// **'문의함에 연결하지 못했어요'**
  String get staffInboxError;

  /// No description provided for @staffAccessRequired.
  ///
  /// In ko, this message translates to:
  /// **'담당자 업무 권한이 필요해요'**
  String get staffAccessRequired;

  /// No description provided for @staffAccessHint.
  ///
  /// In ko, this message translates to:
  /// **'계정 승인과 연결 상태를 다시 확인해 주세요.'**
  String get staffAccessHint;

  /// No description provided for @staffRecheckApproval.
  ///
  /// In ko, this message translates to:
  /// **'승인 상태 다시 확인'**
  String get staffRecheckApproval;

  /// No description provided for @staffNoMedicine.
  ///
  /// In ko, this message translates to:
  /// **'약품 정보 없음'**
  String get staffNoMedicine;

  /// No description provided for @staffNewUnreceived.
  ///
  /// In ko, this message translates to:
  /// **'새 문의 · 수신 확인 전'**
  String get staffNewUnreceived;

  /// No description provided for @staffReceivedWaiting.
  ///
  /// In ko, this message translates to:
  /// **'수신 확인 · 응답 필요'**
  String get staffReceivedWaiting;

  /// No description provided for @staffResponseStale.
  ///
  /// In ko, this message translates to:
  /// **'응답 만료 · 재확인 필요'**
  String get staffResponseStale;

  /// No description provided for @staffResponseUnverified.
  ///
  /// In ko, this message translates to:
  /// **'응답 유효정보 확인 필요'**
  String get staffResponseUnverified;

  /// No description provided for @staffInquiryExpired.
  ///
  /// In ko, this message translates to:
  /// **'문의 기한 만료'**
  String get staffInquiryExpired;

  /// No description provided for @staffCancelled.
  ///
  /// In ko, this message translates to:
  /// **'취소됨'**
  String get staffCancelled;

  /// No description provided for @staffStatusUnknown.
  ///
  /// In ko, this message translates to:
  /// **'상태 확인 필요'**
  String get staffStatusUnknown;

  /// No description provided for @staffIntakeTitle.
  ///
  /// In ko, this message translates to:
  /// **'문의 접수 중지·재개'**
  String get staffIntakeTitle;

  /// No description provided for @staffIntakeHint.
  ///
  /// In ko, this message translates to:
  /// **'관리자만 약국 운영 화면에서 사유를 기록하고 변경할 수 있어요. 변경이 필요하면 관리자에게 요청해 주세요.'**
  String get staffIntakeHint;

  /// No description provided for @staffWorkPharmacy.
  ///
  /// In ko, this message translates to:
  /// **'업무 약국'**
  String get staffWorkPharmacy;

  /// No description provided for @staffPhaseNew.
  ///
  /// In ko, this message translates to:
  /// **'새 문의'**
  String get staffPhaseNew;

  /// No description provided for @staffPhaseWaiting.
  ///
  /// In ko, this message translates to:
  /// **'응답 대기'**
  String get staffPhaseWaiting;

  /// No description provided for @staffPhaseRecheck.
  ///
  /// In ko, this message translates to:
  /// **'재확인 필요'**
  String get staffPhaseRecheck;

  /// No description provided for @staffPhaseUnverified.
  ///
  /// In ko, this message translates to:
  /// **'유효정보 확인 필요'**
  String get staffPhaseUnverified;

  /// No description provided for @staffPhaseExpired.
  ///
  /// In ko, this message translates to:
  /// **'기한 만료'**
  String get staffPhaseExpired;

  /// No description provided for @staffOriginDemo.
  ///
  /// In ko, this message translates to:
  /// **'시연용 자동응답 · 실제 약국 재고 정보가 아닙니다'**
  String get staffOriginDemo;

  /// No description provided for @staffOriginManual.
  ///
  /// In ko, this message translates to:
  /// **'담당자 수동 응답'**
  String get staffOriginManual;

  /// No description provided for @staffOriginUnknown.
  ///
  /// In ko, this message translates to:
  /// **'응답 출처 확인 불가'**
  String get staffOriginUnknown;

  /// No description provided for @staffInquiryLabel.
  ///
  /// In ko, this message translates to:
  /// **'문의'**
  String get staffInquiryLabel;

  /// No description provided for @staffMedicineLabel.
  ///
  /// In ko, this message translates to:
  /// **'약품'**
  String get staffMedicineLabel;

  /// No description provided for @staffDueLabel.
  ///
  /// In ko, this message translates to:
  /// **'응답 기한'**
  String get staffDueLabel;

  /// No description provided for @staffResponseReadOnly.
  ///
  /// In ko, this message translates to:
  /// **'전송된 응답입니다. 이 화면에서는 수정하지 않아요.'**
  String get staffResponseReadOnly;

  /// No description provided for @staffReviewBeforeSend.
  ///
  /// In ko, this message translates to:
  /// **'선택한 응답을 확인한 뒤 전송해 주세요.'**
  String get staffReviewBeforeSend;

  /// No description provided for @staffReceive.
  ///
  /// In ko, this message translates to:
  /// **'문의 수신 확인'**
  String get staffReceive;

  /// No description provided for @staffSendResponse.
  ///
  /// In ko, this message translates to:
  /// **'사용자에게 응답 보내기'**
  String get staffSendResponse;

  /// No description provided for @staffSent.
  ///
  /// In ko, this message translates to:
  /// **'응답 전송 완료'**
  String get staffSent;

  /// No description provided for @staffInactive.
  ///
  /// In ko, this message translates to:
  /// **'취소되었거나 만료된 문의입니다.'**
  String get staffInactive;

  /// No description provided for @staffChoiceAvailable.
  ///
  /// In ko, this message translates to:
  /// **'보유 확인'**
  String get staffChoiceAvailable;

  /// No description provided for @staffChoiceOriginal.
  ///
  /// In ko, this message translates to:
  /// **'원처방약'**
  String get staffChoiceOriginal;

  /// No description provided for @staffChoiceUnavailable.
  ///
  /// In ko, this message translates to:
  /// **'미보유'**
  String get staffChoiceUnavailable;

  /// No description provided for @staffChoiceNone.
  ///
  /// In ko, this message translates to:
  /// **'해당 약품 없음'**
  String get staffChoiceNone;

  /// No description provided for @staffChoiceConsult.
  ///
  /// In ko, this message translates to:
  /// **'상담 가능'**
  String get staffChoiceConsult;

  /// No description provided for @staffChoiceConsultHint.
  ///
  /// In ko, this message translates to:
  /// **'후보 약사 상담'**
  String get staffChoiceConsultHint;

  /// No description provided for @staffChoiceCheck.
  ///
  /// In ko, this message translates to:
  /// **'확인 필요'**
  String get staffChoiceCheck;

  /// No description provided for @staffChoiceCheckHint.
  ///
  /// In ko, this message translates to:
  /// **'추가 확인 후 안내'**
  String get staffChoiceCheckHint;

  /// No description provided for @staffCount.
  ///
  /// In ko, this message translates to:
  /// **'{count}건'**
  String staffCount(int count);

  /// No description provided for @staffMedicineCount.
  ///
  /// In ko, this message translates to:
  /// **'약품 {count}개'**
  String staffMedicineCount(int count);

  /// No description provided for @staffSelectedProgress.
  ///
  /// In ko, this message translates to:
  /// **'{selected}/{total}개 품목 상태 선택 · 전체 선택 후 전송'**
  String staffSelectedProgress(int selected, int total);

  /// No description provided for @staffNewCount.
  ///
  /// In ko, this message translates to:
  /// **'새 문의 {count}건 · 아직 수신 확인 전'**
  String staffNewCount(int count);

  /// No description provided for @staffArrivalCount.
  ///
  /// In ko, this message translates to:
  /// **'새 문의 {count}건이 도착했어요'**
  String staffArrivalCount(int count);

  /// No description provided for @staffNewCountAccessibility.
  ///
  /// In ko, this message translates to:
  /// **'선택한 약국의 수신 확인 전 새 문의 {count}건'**
  String staffNewCountAccessibility(int count);

  /// No description provided for @staffPharmacyPending.
  ///
  /// In ko, this message translates to:
  /// **'{name} · 대기 {count}건'**
  String staffPharmacyPending(String name, int count);

  /// No description provided for @staffRoleDefault.
  ///
  /// In ko, this message translates to:
  /// **'약국 담당자'**
  String get staffRoleDefault;

  /// No description provided for @staffRoleAdmin.
  ///
  /// In ko, this message translates to:
  /// **'운영자 / 관리자'**
  String get staffRoleAdmin;

  /// No description provided for @staffRolePharmacist.
  ///
  /// In ko, this message translates to:
  /// **'약사 · 승인 완료'**
  String get staffRolePharmacist;

  /// No description provided for @staffRoleOperator.
  ///
  /// In ko, this message translates to:
  /// **'프로젝트 운영 담당자'**
  String get staffRoleOperator;

  /// No description provided for @staffRoleApplicant.
  ///
  /// In ko, this message translates to:
  /// **'약사 확인 신청자'**
  String get staffRoleApplicant;

  /// No description provided for @staffRoleUser.
  ///
  /// In ko, this message translates to:
  /// **'일반 사용자'**
  String get staffRoleUser;

  /// No description provided for @staffPushRestoreError.
  ///
  /// In ko, this message translates to:
  /// **'기기 알림 설정을 확인하지 못했어요. 연결을 확인해 주세요.'**
  String get staffPushRestoreError;

  /// No description provided for @staffPushConsentTitle.
  ///
  /// In ko, this message translates to:
  /// **'기기 알림 사용'**
  String get staffPushConsentTitle;

  /// No description provided for @staffPushConsentBody.
  ///
  /// In ko, this message translates to:
  /// **'이 기기의 알림 식별자를 Firebase와 YakRi 서버에 등록합니다. 알림에는 약품명이나 개인정보를 표시하지 않습니다. 기기와 서버 설정이 준비된 경우에만 전달됩니다.'**
  String get staffPushConsentBody;

  /// No description provided for @staffCancel.
  ///
  /// In ko, this message translates to:
  /// **'취소'**
  String get staffCancel;

  /// No description provided for @staffConsentContinue.
  ///
  /// In ko, this message translates to:
  /// **'동의하고 계속'**
  String get staffConsentContinue;

  /// No description provided for @staffPushDenied.
  ///
  /// In ko, this message translates to:
  /// **'기기 설정에서 약리의 알림을 허용해 주세요.'**
  String get staffPushDenied;

  /// No description provided for @staffPushDisableError.
  ///
  /// In ko, this message translates to:
  /// **'기기 알림 해제를 완료하지 못했어요. 연결을 확인하고 다시 시도해 주세요.'**
  String get staffPushDisableError;

  /// No description provided for @staffPushStatusUnknown.
  ///
  /// In ko, this message translates to:
  /// **'등록 상태를 확인하지 못했어요. 끄기를 눌러 정리해 주세요.'**
  String get staffPushStatusUnknown;

  /// No description provided for @staffPushRegisterError.
  ///
  /// In ko, this message translates to:
  /// **'기기 알림을 등록하지 못했어요. 권한과 서버 설정을 확인해 주세요.'**
  String get staffPushRegisterError;

  /// No description provided for @staffOpenSettingsError.
  ///
  /// In ko, this message translates to:
  /// **'설정을 열지 못했어요. 기기 설정에서 약리 알림을 확인해 주세요.'**
  String get staffOpenSettingsError;

  /// No description provided for @staffAccessNeededError.
  ///
  /// In ko, this message translates to:
  /// **'담당자 로그인과 업무 승인이 필요해요.'**
  String get staffAccessNeededError;

  /// No description provided for @staffRefreshError.
  ///
  /// In ko, this message translates to:
  /// **'문의 갱신에 연결하지 못했어요. 기존 목록을 유지했어요. 다시 시도해 주세요.'**
  String get staffRefreshError;

  /// No description provided for @staffResponseSaved.
  ///
  /// In ko, this message translates to:
  /// **'응답을 저장했어요.'**
  String get staffResponseSaved;

  /// No description provided for @staffAccessChanged.
  ///
  /// In ko, this message translates to:
  /// **'담당자 업무 권한이 변경됐어요. 다시 확인해 주세요.'**
  String get staffAccessChanged;

  /// No description provided for @staffPermissionNetworkError.
  ///
  /// In ko, this message translates to:
  /// **'권한 확인에 연결하지 못해 작업을 보내지 않았어요. 다시 시도해 주세요.'**
  String get staffPermissionNetworkError;

  /// No description provided for @staffActionTimeout.
  ///
  /// In ko, this message translates to:
  /// **'처리 결과 확인 시간이 초과됐어요. 목록을 갱신해 결과를 확인해 주세요.'**
  String get staffActionTimeout;

  /// No description provided for @staffResponseError.
  ///
  /// In ko, this message translates to:
  /// **'응답을 저장하지 못했어요. 취소·만료 상태를 확인해 주세요.'**
  String get staffResponseError;

  /// No description provided for @staffSigningOut.
  ///
  /// In ko, this message translates to:
  /// **'로그아웃 중이에요.'**
  String get staffSigningOut;

  /// No description provided for @staffSignOutError.
  ///
  /// In ko, this message translates to:
  /// **'로그아웃하지 못했어요. 연결을 확인하고 다시 시도해 주세요.'**
  String get staffSignOutError;

  /// No description provided for @staffPushPreparing.
  ///
  /// In ko, this message translates to:
  /// **'기기 알림 준비 중'**
  String get staffPushPreparing;

  /// No description provided for @staffPushRetryDisable.
  ///
  /// In ko, this message translates to:
  /// **'기기 알림 해제 다시 시도'**
  String get staffPushRetryDisable;

  /// No description provided for @staffPushDisable.
  ///
  /// In ko, this message translates to:
  /// **'기기 알림 끄기'**
  String get staffPushDisable;

  /// No description provided for @staffPushEnable.
  ///
  /// In ko, this message translates to:
  /// **'기기 알림 켜기'**
  String get staffPushEnable;

  /// No description provided for @staffPushPreparingHint.
  ///
  /// In ko, this message translates to:
  /// **'백그라운드 알림은 서버와 기기 연결을 준비 중이에요.'**
  String get staffPushPreparingHint;

  /// No description provided for @staffPushDisablingHint.
  ///
  /// In ko, this message translates to:
  /// **'해제가 완료되지 않았어요. 연결 후 다시 시도해 주세요.'**
  String get staffPushDisablingHint;

  /// No description provided for @staffPushUnconfirmedHint.
  ///
  /// In ko, this message translates to:
  /// **'등록 상태를 확인하지 못했어요. 끄기를 눌러 정리하거나 연결을 확인해 주세요.'**
  String get staffPushUnconfirmedHint;

  /// No description provided for @staffPushEnabledHint.
  ///
  /// In ko, this message translates to:
  /// **'기기가 등록됐어요. 알림 전달은 서버 연결 상태를 별도로 확인해야 해요.'**
  String get staffPushEnabledHint;

  /// No description provided for @staffPushConsentHint.
  ///
  /// In ko, this message translates to:
  /// **'기기 등록과 알림 권한은 동의 후 진행해요.'**
  String get staffPushConsentHint;

  /// No description provided for @staffPushOtherPharmacy.
  ///
  /// In ko, this message translates to:
  /// **'다른 약국의 알림이 등록되어 있어요. 변경하려면 먼저 기기 알림을 꺼 주세요.'**
  String get staffPushOtherPharmacy;

  /// No description provided for @staffOpenSettings.
  ///
  /// In ko, this message translates to:
  /// **'설정 열기'**
  String get staffOpenSettings;

  /// No description provided for @staffReceiptSaved.
  ///
  /// In ko, this message translates to:
  /// **'문의 수신을 확인했어요.'**
  String get staffReceiptSaved;

  /// No description provided for @staffLiveStopError.
  ///
  /// In ko, this message translates to:
  /// **'잠금 화면 현황을 끄지 못했어요. 다시 시도해 주세요.'**
  String get staffLiveStopError;

  /// No description provided for @staffLiveStartError.
  ///
  /// In ko, this message translates to:
  /// **'실시간 현황을 시작하지 못했어요. 기기 설정과 iOS 버전을 확인해 주세요.'**
  String get staffLiveStartError;

  /// No description provided for @staffLiveTitle.
  ///
  /// In ko, this message translates to:
  /// **'잠금 화면 업무 현황'**
  String get staffLiveTitle;

  /// No description provided for @staffLiveHint.
  ///
  /// In ko, this message translates to:
  /// **'업무 화면을 보는 동안 최근 목록의 새 문의 수와 마지막 확인 시각을 표시해요. 잠금 중에는 iOS가 허용할 때만 간헐적으로 갱신하며, 즉시 알림이나 갱신을 보장하지 않아요.'**
  String get staffLiveHint;

  /// No description provided for @staffLiveChecking.
  ///
  /// In ko, this message translates to:
  /// **'기기 지원 확인 중'**
  String get staffLiveChecking;

  /// No description provided for @staffLiveTurnOff.
  ///
  /// In ko, this message translates to:
  /// **'잠금 화면 현황 끄기'**
  String get staffLiveTurnOff;

  /// No description provided for @staffLiveUnavailable.
  ///
  /// In ko, this message translates to:
  /// **'실시간 현황을 사용할 수 없음'**
  String get staffLiveUnavailable;

  /// No description provided for @staffLiveTurnOn.
  ///
  /// In ko, this message translates to:
  /// **'잠금 화면 현황 켜기'**
  String get staffLiveTurnOn;

  /// No description provided for @setupLocationTitle.
  ///
  /// In ko, this message translates to:
  /// **'위치 설정'**
  String get setupLocationTitle;

  /// No description provided for @setupLocationNotice.
  ///
  /// In ko, this message translates to:
  /// **'위치는 주변 약국 거리 계산에만 사용하고 약국에는 전달하지 않아요.'**
  String get setupLocationNotice;

  /// No description provided for @setupUseCurrent.
  ///
  /// In ko, this message translates to:
  /// **'현재 위치 사용'**
  String get setupUseCurrent;

  /// No description provided for @setupUseAddress.
  ///
  /// In ko, this message translates to:
  /// **'주소로 직접 설정'**
  String get setupUseAddress;

  /// No description provided for @setupChooseList.
  ///
  /// In ko, this message translates to:
  /// **'약국 목록으로 선택'**
  String get setupChooseList;

  /// No description provided for @setupChangeLocation.
  ///
  /// In ko, this message translates to:
  /// **'위치 다시 설정'**
  String get setupChangeLocation;

  /// No description provided for @setupNearbyTitle.
  ///
  /// In ko, this message translates to:
  /// **'주변 약국을\n확인해 보세요'**
  String get setupNearbyTitle;

  /// No description provided for @setupNearby.
  ///
  /// In ko, this message translates to:
  /// **'주변 약국'**
  String get setupNearby;

  /// No description provided for @setupSelectNearby.
  ///
  /// In ko, this message translates to:
  /// **'주변 약국 선택'**
  String get setupSelectNearby;

  /// No description provided for @setupMapNotice.
  ///
  /// In ko, this message translates to:
  /// **'위치는 거리 계산에만 사용하며 약국·문의에 저장하지 않아요.'**
  String get setupMapNotice;

  /// No description provided for @setupLocating.
  ///
  /// In ko, this message translates to:
  /// **'현재 위치를 확인하고 있어요'**
  String get setupLocating;

  /// No description provided for @setupSetLocation.
  ///
  /// In ko, this message translates to:
  /// **'주변 약국을 찾을 위치를 설정해 주세요'**
  String get setupSetLocation;

  /// No description provided for @setupRetryPharmacies.
  ///
  /// In ko, this message translates to:
  /// **'약국 위치 다시 확인'**
  String get setupRetryPharmacies;

  /// No description provided for @homeNearbyTab.
  ///
  /// In ko, this message translates to:
  /// **'약국 찾기'**
  String get homeNearbyTab;

  /// No description provided for @officialMedicineInformationLink.
  ///
  /// In ko, this message translates to:
  /// **'식약처에서 의약품 정보 확인'**
  String get officialMedicineInformationLink;

  /// No description provided for @officialMedicineInformationLinkFailure.
  ///
  /// In ko, this message translates to:
  /// **'식약처 페이지를 열지 못했어요. 다시 시도해 주세요.'**
  String get officialMedicineInformationLinkFailure;

  /// No description provided for @homeAskTitle.
  ///
  /// In ko, this message translates to:
  /// **'약 문의하기'**
  String get homeAskTitle;

  /// No description provided for @homeSearchPlaceholder.
  ///
  /// In ko, this message translates to:
  /// **'어떤 약을 찾으세요?'**
  String get homeSearchPlaceholder;

  /// No description provided for @homePhotoPrivacy.
  ///
  /// In ko, this message translates to:
  /// **'사진은 기기 안에서만 읽고 지워요'**
  String get homePhotoPrivacy;

  /// No description provided for @homeShortcutsTitle.
  ///
  /// In ko, this message translates to:
  /// **'약국과 내 기록'**
  String get homeShortcutsTitle;

  /// No description provided for @nearbyShort.
  ///
  /// In ko, this message translates to:
  /// **'주변 약국'**
  String get nearbyShort;

  /// No description provided for @nearbyTab.
  ///
  /// In ko, this message translates to:
  /// **'약국찾기'**
  String get nearbyTab;

  /// No description provided for @activeInquiryWaiting.
  ///
  /// In ko, this message translates to:
  /// **'응답을 기다리는 중'**
  String get activeInquiryWaiting;

  /// No description provided for @recordsTab.
  ///
  /// In ko, this message translates to:
  /// **'내역'**
  String get recordsTab;

  /// No description provided for @myInfoTab.
  ///
  /// In ko, this message translates to:
  /// **'내 정보'**
  String get myInfoTab;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'ko'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ko':
      return AppLocalizationsKo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
