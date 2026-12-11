// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'YakRi';

  @override
  String get settings => 'Settings';

  @override
  String get appLanguage => 'App language';

  @override
  String get languageSystem => 'Follow device settings';

  @override
  String get languageKo => '한국어';

  @override
  String get languageEn => 'English';

  @override
  String get languageDescription => 'Choose the app language. Your choice is saved for next time.';

  @override
  String get languageScope =>
      'Medicine names and official documents remain in their original language. Some screens are currently available in Korean only.';

  @override
  String get languageSaveFailed => 'Could not save your language. Please try again.';

  @override
  String get settingsDescription => 'Manage your account and app preferences.';

  @override
  String get myAccount => 'My account';

  @override
  String get login => 'Sign in';

  @override
  String get appUsage => 'App preferences';

  @override
  String get locationPermission => 'Location permission';

  @override
  String get locationPermissionHint => 'Change location permission in device settings';

  @override
  String get consentHistory => 'Consent history / withdrawal';

  @override
  String get consentError => 'Could not load consent status';

  @override
  String get consentAccepted => 'Consent given';

  @override
  String get consentPending => 'Consent not given';

  @override
  String get policies => 'Information and policies';

  @override
  String get terms => 'Terms of service';

  @override
  String get privacy => 'Privacy policy';

  @override
  String get privacyPrinciples => 'Privacy principles';

  @override
  String get privacyHint => 'Collection, use and retention';

  @override
  String get serviceBoundaries => 'What this app does not do';

  @override
  String get serviceScopeHint => 'View service scope';

  @override
  String get dataManagement => 'Data management';

  @override
  String get deleteAllData => 'Delete all my data';

  @override
  String get deleteAllHint => 'Permanently delete your account and saved data';

  @override
  String get medicalBoundary =>
      'YakRi does not recommend medicines or confirm dispensing availability. The pharmacist makes the final decision.';

  @override
  String get greeting => 'Hello';

  @override
  String get homeEyebrow => 'When you need it, quickly';

  @override
  String get homeTitle => 'Looking for a\nmedicine today?';

  @override
  String get searchByName => 'Find by medicine name';

  @override
  String get searchByNameHint => 'Enter a name to check medicine information';

  @override
  String get searchPrescription => 'Find from a prescription or medicine bag photo';

  @override
  String get nearbyPharmacies => 'Find nearby pharmacies';

  @override
  String get myActivity => 'My activity';

  @override
  String get shortcuts => 'Shortcuts';

  @override
  String get savedMedicines => 'My medicines';

  @override
  String get savedMedicinesHint => 'Saved medicines';

  @override
  String get inquiryHistory => 'Inquiry history';

  @override
  String get inquiryHistoryHint => 'Check pharmacy responses';

  @override
  String get homeTab => 'Home';

  @override
  String get searchTab => 'Search';

  @override
  String get historyTab => 'History';

  @override
  String get splashTagline => 'Connecting you to medicine';

  @override
  String greetingNamed(String name) {
    return 'Hello, $name';
  }

  @override
  String get liveMedicineTitle => 'Show medicine name in Live Activity';

  @override
  String get liveMedicineHint =>
      'Others may see it on your Lock Screen and Dynamic Island. Only the first medicine and the count of the others are shown.';

  @override
  String get liveOldActivityError =>
      'Could not end the previous Live Activity. Please check your Lock Screen.';

  @override
  String get liveHideStopped => 'Could not update the display, so the Live Activity was ended.';

  @override
  String get liveHideFailed =>
      'Could not confirm that the medicine name is hidden. Please end the Live Activity yourself.';

  @override
  String get liveShowFailed => 'Could not show the medicine name. Please try again.';

  @override
  String get inqCleanupError =>
      'Your inquiry was sent, but the device could not clear its retry information. Check inquiry history and settings before sending another.';

  @override
  String get inqPhoneError =>
      'Could not open the phone app. Please call the displayed number directly.';

  @override
  String get inqNetworkError => 'Check your connection and try again.';

  @override
  String get inqTitle => 'Pharmacy inquiry';

  @override
  String get inqSaving => 'Saving…';

  @override
  String get inqSend => 'Send inquiry';

  @override
  String get inqChoosePharmacy => 'Choose a pharmacy';

  @override
  String get inqReview => 'Review your inquiry';

  @override
  String get inqReviewHint => 'Check the medicine and selected pharmacy before sending.';

  @override
  String get inqCancelledTitle => 'Inquiry cancelled';

  @override
  String get inqResponseTitle => 'Check the pharmacy response';

  @override
  String get inqExpiredTitle => 'Inquiry expired';

  @override
  String get inqReceivedTitle => 'Inquiry received';

  @override
  String get inqQueuedHint =>
      'Your inquiry was saved.\nPlease wait for the pharmacy to check and respond.';

  @override
  String get inqStatusHint => 'Check your inquiry status and responses for each medicine here.';

  @override
  String get inqNearby => 'Nearby pharmacies';

  @override
  String get inqSelectedPharmacy => 'Selected pharmacy';

  @override
  String get inqLinkedStaff => 'Sent to the linked pharmacy representative';

  @override
  String get inqMedicines => 'Medicines in this inquiry';

  @override
  String get inqResponseArrived => 'A response has arrived';

  @override
  String get inqReceiptConfirmed => 'Receipt confirmed';

  @override
  String get inqCancelled => 'Inquiry cancelled';

  @override
  String get inqAwaitingReceipt => 'Inquiry received · Awaiting pharmacy confirmation';

  @override
  String get inqResponseTime => 'Response time';

  @override
  String get inqValidTime => 'Valid until';

  @override
  String get inqUnverified => 'Validity needs confirmation';

  @override
  String get inqStale => 'Response expired · Confirm again';

  @override
  String get inqDemoReply =>
      'This is an automatically generated demo response, not actual inventory.';

  @override
  String get inqProjectReply =>
      'This is a manual response from a project operator. Confirm with the actual pharmacy before visiting.';

  @override
  String get inqDetails => 'Inquiry details';

  @override
  String get inqNumber => 'Inquiry number';

  @override
  String get inqHome => 'Back to home';

  @override
  String get inqRefresh => 'Refresh inquiry status';

  @override
  String get inqCancel => 'Cancel inquiry';

  @override
  String get inqProjectDisclaimer =>
      'A project operator checks this inquiry.\nConfirmation of receipt does not mean stock or dispensing is available.\nPlease confirm with the actual pharmacy before visiting.';

  @override
  String get inqResponseAvailable => 'Original medicine reported in stock';

  @override
  String get inqResponseConsult => 'Consult a pharmacist about an equivalent ingredient';

  @override
  String get inqResponseUnavailable => 'Reported unavailable';

  @override
  String get inqResponseUnknown => 'Confirmation needed';

  @override
  String get inqNextActions => 'What you can do now';

  @override
  String get inqWaitReceipt =>
      'The pharmacy has not checked your inquiry yet. If you cannot wait, call to confirm directly.';

  @override
  String get inqWaitResponse =>
      'The pharmacy confirmed receipt. Waiting for responses for each medicine. Call directly if urgent.';

  @override
  String get inqReadyHint =>
      'Check the response time and status of each medicine. You can call the pharmacy again before visiting.';

  @override
  String get inqStaleHint =>
      'This response has expired. Do not treat it as current; call to confirm again.';

  @override
  String get inqUnverifiedHint =>
      'The validity of this response is unknown. Call to confirm again.';

  @override
  String get inqExpiredHint =>
      'This inquiry has expired. Call or choose another pharmacy to send a new inquiry.';

  @override
  String get inqCancelledHint =>
      'This inquiry was cancelled. Choose another pharmacy or call directly.';

  @override
  String get inqUnavailableHint =>
      'Please check the inquiry status again. Call the listed number if urgent.';

  @override
  String get inqJustReceived => 'Your inquiry was just received.';

  @override
  String get inqCall => 'Call to confirm';

  @override
  String get inqNoPhone => 'The phone number for this pharmacy is unavailable.';

  @override
  String get inqChooseAnother => 'Choose another pharmacy';

  @override
  String get inqChooseAnotherHint =>
      'This inquiry remains in your history. Choose another pharmacy before sending a new inquiry.';

  @override
  String inqDistanceApprox(int meters) {
    return 'About $meters m';
  }

  @override
  String inqElapsedMinutes(int minutes) {
    return '$minutes min since submission';
  }

  @override
  String get staffWorkName => 'Incoming inquiries';

  @override
  String get staffInbox => 'Pharmacy inbox';

  @override
  String get staffAccessCheck => 'Checking staff access';

  @override
  String get staffRefreshInbox => 'Refresh inbox';

  @override
  String get staffMenu => 'Workspace menu';

  @override
  String get staffAccountAccess => 'My account and access';

  @override
  String get staffSettings => 'Settings';

  @override
  String get staffPatientMode => 'Patient view';

  @override
  String get staffSignOut => 'Sign out';

  @override
  String get staffDetails => 'Inquiry details';

  @override
  String get staffChooseInquiry => 'Select an inquiry from the list.';

  @override
  String get staffInventoryImport => 'Inventory · Import';

  @override
  String get staffIntro => 'Review incoming inquiries\nand respond for each medicine.';

  @override
  String get staffNeedsReply => 'Needs response';

  @override
  String get staffCompleted => 'Responded';

  @override
  String get staffWorking => 'Processing…';

  @override
  String get staffAutoRefresh => 'Automatic refresh · every 5 seconds';

  @override
  String get staffNoNew => 'No new inquiries awaiting receipt';

  @override
  String get staffForegroundNotice =>
      'New inquiries are checked while this screen is open. Device alerts are unavailable when you leave the app.';

  @override
  String get staffConfirm => 'View';

  @override
  String get staffSoundTitle => 'Sound for new inquiries on this screen';

  @override
  String get staffSoundHint =>
      'Plays only while this screen is visible. Sound depends on your device settings.';

  @override
  String get staffQueue => 'Inquiries';

  @override
  String get staffAll => 'All';

  @override
  String get staffEmptyAll => 'No inquiries yet';

  @override
  String get staffEmptyWaiting => 'No inquiries need a response';

  @override
  String get staffEmptyFilter => 'No inquiries in this status';

  @override
  String get staffEmptyAllHint =>
      'Inquiries appear here after a user selects a medicine and pharmacy.';

  @override
  String get staffEmptyFilterHint => 'Check the other filters for inquiries.';

  @override
  String get staffGuide => 'Response guidance';

  @override
  String get staffProjectResponseHint => 'This is a manual response from a project operator.';

  @override
  String get staffPharmacyResponseHint => 'Respond using information confirmed by the pharmacy.';

  @override
  String get staffVerifyBeforeVisit => 'Confirm visit and dispensing availability at the pharmacy.';

  @override
  String get staffRetry => 'Try again';

  @override
  String get staffInboxError => 'Could not connect to the inbox';

  @override
  String get staffAccessRequired => 'Staff access is required';

  @override
  String get staffAccessHint => 'Check your account approval and connection.';

  @override
  String get staffRecheckApproval => 'Check approval again';

  @override
  String get staffNoMedicine => 'No medicine information';

  @override
  String get staffNewUnreceived => 'New inquiry · Not yet acknowledged';

  @override
  String get staffReceivedWaiting => 'Acknowledged · Response needed';

  @override
  String get staffResponseStale => 'Response expired · Confirm again';

  @override
  String get staffResponseUnverified => 'Response validity needs confirmation';

  @override
  String get staffInquiryExpired => 'Inquiry expired';

  @override
  String get staffCancelled => 'Cancelled';

  @override
  String get staffStatusUnknown => 'Status needs confirmation';

  @override
  String get staffIntakeTitle => 'Pause or resume inquiries';

  @override
  String get staffIntakeHint =>
      'Only an administrator can change this in the pharmacy management screen. Ask an administrator if a change is needed.';

  @override
  String get staffWorkPharmacy => 'Work pharmacy';

  @override
  String get staffPhaseNew => 'New inquiry';

  @override
  String get staffPhaseWaiting => 'Awaiting response';

  @override
  String get staffPhaseRecheck => 'Confirmation needed';

  @override
  String get staffPhaseUnverified => 'Validity needs confirmation';

  @override
  String get staffPhaseExpired => 'Expired';

  @override
  String get staffOriginDemo => 'Demo auto-response · not actual pharmacy stock';

  @override
  String get staffOriginManual => 'Manual staff response';

  @override
  String get staffOriginUnknown => 'Response source unavailable';

  @override
  String get staffInquiryLabel => 'Inquiry';

  @override
  String get staffMedicineLabel => 'Medicines';

  @override
  String get staffDueLabel => 'Response deadline';

  @override
  String get staffResponseReadOnly => 'This response has been sent and cannot be edited here.';

  @override
  String get staffReviewBeforeSend => 'Review the selected responses before sending.';

  @override
  String get staffReceive => 'Confirm receipt';

  @override
  String get staffSendResponse => 'Send response to user';

  @override
  String get staffSent => 'Response sent';

  @override
  String get staffInactive => 'This inquiry was cancelled or expired.';

  @override
  String get staffChoiceAvailable => 'In stock';

  @override
  String get staffChoiceOriginal => 'Original medicine';

  @override
  String get staffChoiceUnavailable => 'Not in stock';

  @override
  String get staffChoiceNone => 'Medicine unavailable';

  @override
  String get staffChoiceConsult => 'Consultation';

  @override
  String get staffChoiceConsultHint => 'Ask the pharmacist';

  @override
  String get staffChoiceCheck => 'Check needed';

  @override
  String get staffChoiceCheckHint => 'Confirm before responding';

  @override
  String staffCount(int count) {
    return '$count';
  }

  @override
  String staffMedicineCount(int count) {
    return '$count medicines';
  }

  @override
  String staffSelectedProgress(int selected, int total) {
    return '$selected/$total medicines selected · Select all before sending';
  }

  @override
  String staffNewCount(int count) {
    return '$count new inquiries · Not yet acknowledged';
  }

  @override
  String staffArrivalCount(int count) {
    return '$count new inquiries arrived';
  }

  @override
  String staffNewCountAccessibility(int count) {
    return '$count new inquiries awaiting acknowledgment for the selected pharmacy';
  }

  @override
  String staffPharmacyPending(String name, int count) {
    return '$name · $count waiting';
  }

  @override
  String get staffRoleDefault => 'Pharmacy staff';

  @override
  String get staffRoleAdmin => 'Operator / Administrator';

  @override
  String get staffRolePharmacist => 'Pharmacist · Approved';

  @override
  String get staffRoleOperator => 'Project operator';

  @override
  String get staffRoleApplicant => 'Pharmacist applicant';

  @override
  String get staffRoleUser => 'User';

  @override
  String get staffPushRestoreError =>
      'Could not check device alert settings. Check your connection.';

  @override
  String get staffPushConsentTitle => 'Enable device alerts';

  @override
  String get staffPushConsentBody =>
      'The device notification identifier will be registered with Firebase and YakRi. Alerts do not contain medicine names or personal information. Delivery requires configured device and server settings.';

  @override
  String get staffCancel => 'Cancel';

  @override
  String get staffConsentContinue => 'Agree and continue';

  @override
  String get staffPushDenied => 'Allow YakRi notifications in device settings.';

  @override
  String get staffPushDisableError =>
      'Could not finish disabling device alerts. Check your connection and try again.';

  @override
  String get staffPushStatusUnknown =>
      'Could not confirm registration. Turn alerts off to clear it.';

  @override
  String get staffPushRegisterError =>
      'Could not register device alerts. Check permissions and server configuration.';

  @override
  String get staffOpenSettingsError =>
      'Could not open settings. Check YakRi notifications in device settings.';

  @override
  String get staffAccessNeededError => 'Staff sign-in and work approval are required.';

  @override
  String get staffRefreshError =>
      'Could not refresh inquiries. The previous list was retained. Please try again.';

  @override
  String get staffResponseSaved => 'Response saved.';

  @override
  String get staffAccessChanged => 'Staff access has changed. Please check again.';

  @override
  String get staffPermissionNetworkError =>
      'Could not verify access, so the action was not sent. Try again.';

  @override
  String get staffActionTimeout => 'The result timed out. Refresh the list to check the outcome.';

  @override
  String get staffResponseError =>
      'Could not save the response. Check whether the inquiry was cancelled or expired.';

  @override
  String get staffSigningOut => 'Signing out.';

  @override
  String get staffSignOutError => 'Could not sign out. Check your connection and try again.';

  @override
  String get staffPushPreparing => 'Device alerts being prepared';

  @override
  String get staffPushRetryDisable => 'Retry disabling device alerts';

  @override
  String get staffPushDisable => 'Turn off device alerts';

  @override
  String get staffPushEnable => 'Turn on device alerts';

  @override
  String get staffPushPreparingHint => 'Background alerts require server and device setup.';

  @override
  String get staffPushDisablingHint => 'Disable was not completed. Reconnect and retry.';

  @override
  String get staffPushUnconfirmedHint =>
      'Registration is unconfirmed. Turn alerts off to clear it or check your connection.';

  @override
  String get staffPushEnabledHint =>
      'Device registered. Alert delivery also requires server connectivity.';

  @override
  String get staffPushConsentHint =>
      'Device registration and notification permission require consent.';

  @override
  String get staffPushOtherPharmacy =>
      'Alerts are registered for another pharmacy. Turn them off before changing.';

  @override
  String get staffOpenSettings => 'Open settings';

  @override
  String get staffReceiptSaved => 'Inquiry receipt confirmed.';

  @override
  String get staffLiveStopError => 'Could not turn off the Lock Screen activity. Please try again.';

  @override
  String get staffLiveStartError =>
      'Could not start the Live Activity. Check device settings and your iOS version.';

  @override
  String get staffLiveTitle => 'Lock Screen workspace status';

  @override
  String get staffLiveHint =>
      'Shows the recent new inquiry count and last check time while the workspace is open. When locked, iOS may refresh intermittently; immediate alerts and updates are not guaranteed.';

  @override
  String get staffLiveChecking => 'Checking device support';

  @override
  String get staffLiveTurnOff => 'Turn off Lock Screen status';

  @override
  String get staffLiveUnavailable => 'Live Activity unavailable';

  @override
  String get staffLiveTurnOn => 'Turn on Lock Screen status';

  @override
  String get setupLocationTitle => 'Location settings';

  @override
  String get setupLocationNotice =>
      'Your location is used only to calculate distances and is not sent to pharmacies.';

  @override
  String get setupUseCurrent => 'Use current location';

  @override
  String get setupUseAddress => 'Set an address';

  @override
  String get setupChooseList => 'Choose from pharmacy list';

  @override
  String get setupChangeLocation => 'Change location';

  @override
  String get setupNearbyTitle => 'Explore nearby\npharmacies';

  @override
  String get setupNearby => 'Nearby pharmacies';

  @override
  String get setupSelectNearby => 'Choose a nearby pharmacy';

  @override
  String get setupMapNotice =>
      'Your location is used to calculate distance and is not saved in pharmacies or inquiries.';

  @override
  String get setupLocating => 'Finding your current location';

  @override
  String get setupSetLocation => 'Set a location to find nearby pharmacies';

  @override
  String get setupRetryPharmacies => 'Retry pharmacy locations';

  @override
  String get homeNearbyTab => 'Pharmacies';

  @override
  String get officialMedicineInformationLink => 'Check official medicine information (MFDS)';

  @override
  String get officialMedicineInformationLinkFailure =>
      'Could not open the MFDS website. Try again.';

  @override
  String get homeAskTitle => 'Ask pharmacies';

  @override
  String get homeSearchPlaceholder => 'Which medicine are you looking for?';

  @override
  String get homePhotoPrivacy => 'Photos are read on this device and deleted';

  @override
  String get homeShortcutsTitle => 'Pharmacies and records';

  @override
  String get nearbyShort => 'Nearby';

  @override
  String get nearbyTab => 'Pharmacies';

  @override
  String get activeInquiryWaiting => 'Waiting for answers';

  @override
  String get recordsTab => 'Records';

  @override
  String get myInfoTab => 'My info';
}
