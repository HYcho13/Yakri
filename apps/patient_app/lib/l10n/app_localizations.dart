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
