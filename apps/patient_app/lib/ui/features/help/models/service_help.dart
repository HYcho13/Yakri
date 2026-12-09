enum ServiceHelpIntent {
  medicineSearch,
  prescriptionScan,
  location,
  inquiryRecords,
  pharmacyApproval,
  inventoryCsv,
  language,
  accountDeletion,
  medical,
  private,
  live,
  pharmacyHours,
  unknown,
}

class ServiceHelpTopic {
  const ServiceHelpTopic(
    this.intent,
    this.questionKo,
    this.questionEn,
    this.answerKo,
    this.answerEn,
  );

  final ServiceHelpIntent intent;
  final String questionKo;
  final String questionEn;
  final String answerKo;
  final String answerEn;

  String question(bool english) => english ? questionEn : questionKo;
  String answer(bool english) => english ? answerEn : answerKo;
}

const serviceHelpContentVersion = '2026-11-17';
const serviceHelpTopics = <ServiceHelpTopic>[
  ServiceHelpTopic(
    ServiceHelpIntent.medicineSearch,
    '약품은 어떻게 검색하나요?',
    'How do I search for a medicine?',
    '약품명을 입력한 뒤 기준정보에 표시된 제품명·함량·제형을 직접 확인하고 선택해 주세요. 검색 결과가 없으면 이름이나 함량을 다시 확인해 주세요. 검색 결과는 복용 적합성이나 현재 약국 보유 여부를 뜻하지 않습니다.',
    'Enter a medicine name, then check and select the exact product name, strength and dosage form in the catalog. If there are no results, check the name or strength. A search result does not establish suitability or current pharmacy stock.',
  ),
  ServiceHelpTopic(
    ServiceHelpIntent.prescriptionScan,
    '처방전 촬영은 어떻게 하나요?',
    'How do I scan a prescription?',
    '약리 앱의 촬영 기능에서 약품명 후보를 확인·수정한 뒤 공식 제품을 직접 선택해 주세요. 촬영 결과가 처방이나 복용 지시를 대신하지는 않습니다. 이 도움말에는 처방전 사진이나 원문을 보내지 마세요.',
    'Use the scan feature, review and correct the recognized medicine names, then select the official product yourself. Recognition does not replace a prescription or dosing instructions. Do not enter prescription images or text in this guide.',
  ),
  ServiceHelpTopic(
    ServiceHelpIntent.location,
    '위치 권한을 거절했어요',
    'I declined location access',
    '앱의 위치 권한 설정을 확인하거나, 주소·장소 검색으로 주변 약국을 찾아보세요. 위치 권한을 허용하지 않아도 주소 검색은 사용할 수 있습니다.',
    'Check the app location permission in system settings, or find nearby pharmacies using an address or place search. Address search remains available when location permission is declined.',
  ),
  ServiceHelpTopic(
    ServiceHelpIntent.inquiryRecords,
    '문의와 응답 기록은 어디서 보나요?',
    'Where are my inquiries and replies?',
    '문의를 보낸 계정으로 로그인한 뒤 문의 기록에서 확인해 주세요. 응답의 확인 시각·만료 상태와 모의 응답 여부도 함께 살펴보세요. 이 도움말은 실시간 문의 상태나 현재 재고를 조회하지 않습니다.',
    'Sign in with the account that sent the inquiry and open inquiry history. Check the reply time, expiry and whether it is a simulated reply. This guide does not look up live inquiry status or current inventory.',
  ),
  ServiceHelpTopic(
    ServiceHelpIntent.pharmacyApproval,
    '약국 담당자는 언제 승인되나요?',
    'When is pharmacy access approved?',
    '담당자 신청서와 면허·소속 증빙을 제출하면 검토 결과에 따라 업무 권한이 연결됩니다. 번호 입력만으로 약사 자격이 확인되거나 바로 승인되는 것은 아닙니다. 보완 요청을 받은 경우 내용을 수정해 다시 제출해 주세요.',
    'Submit the staff application and license/affiliation evidence. Work access is connected after review. Entering a number alone does not verify a pharmacist or grant approval. Correct and resubmit the application if more information is requested.',
  ),
  ServiceHelpTopic(
    ServiceHelpIntent.inventoryCsv,
    '재고 CSV는 어떻게 가져오나요?',
    'How do I import inventory CSV?',
    '승인된 소속 약국 계정으로 약국 업무의 재고 관리에 들어가세요. UTF-8 CSV의 약품코드·약품명·재고수량·단위·기준시각을 확인하고, 미리보기를 검토한 뒤 명시적으로 반영합니다. 한 번에 1MB·500품목까지이며, 로컬 모의 코드는 운영 기준정보와 다릅니다. 인쇄 재고표는 JPG·PNG를 기기 안에서 OCR로 읽고 5개 필드를 수정·확인합니다. 단위·기준시각은 추정하지 않습니다. 확인한 초안은 CSV 경로로 서버 미리보기를 거친 뒤 별도 확정해야 합니다.',
    'Use an approved pharmacy assignment to open inventory management. Check the UTF-8 CSV product code, exact name, quantity, unit and stock timestamp; review the preview and confirm explicitly. The limit is 1MB and 500 products. Local mock codes differ from the production catalog. For printed stock, recognize JPG/PNG on the device, then correct and verify all five fields. Units and timestamps are not inferred. The reviewed draft uses the CSV server-preview path and requires a separate commit.',
  ),
  ServiceHelpTopic(
    ServiceHelpIntent.language,
    '한국어·영어는 어디서 바꾸나요?',
    'Where can I change the language?',
    '앱 설정의 언어 옵션에서 한국어·영어 또는 기기 설정을 선택해 주세요. 이 도움말은 기기나 계정 설정을 자동으로 바꾸지 않습니다.',
    'Open Language in app settings and choose Korean, English or the device language. This guide does not automatically change device or account settings.',
  ),
  ServiceHelpTopic(
    ServiceHelpIntent.accountDeletion,
    '계정과 데이터는 어떻게 삭제하나요?',
    'How can I delete my account and data?',
    '설정의 내 데이터 전체 삭제에서 본인 확인과 삭제 범위를 확인한 뒤 직접 진행해 주세요. 도움말에서 질문을 선택하는 것만으로 계정이나 문의가 삭제되지는 않습니다.',
    'Use Delete all my data in Settings, verify your identity and review the deletion scope before proceeding yourself. Asking a help question does not delete an account or inquiry.',
  ),
];

final _private = RegExp(
  r'[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}|\d{6}\s*[-–]\s*\d{7}|01[016789][\s-]?\d{3,4}[\s-]?\d{4}|비밀번호\s*[:=]|password\s*[:=]',
  caseSensitive: false,
);
final _medical = RegExp(
  r'추천|복용량|몇\s*(알|정)|먹어|먹을|부작용|증상|진단|대체약|같이.{0,5}복용|효능|약.{0,6}효과|dose|dosage|recommend|symptom|diagnos|side\s*effect|take.{0,15}(pill|tablet|medicine)',
  caseSensitive: false,
);
final _hours = RegExp(
  r'영업\s*시간|오픈|마감|문.{0,6}(열|닫)|몇\s*시.{0,6}(까지|부터)|opening\s*hours|when.{0,16}(open|close)',
  caseSensitive: false,
);
final _live = RegExp(
  r'(지금|현재|실시간|오늘).{0,20}(재고|보유|몇\s*개|내\s*문의|응답\s*상태)|(재고|보유).{0,10}(있어|있나|있니|있나요|알려|조회)|current stock|in stock|my inquiry status',
  caseSensitive: false,
);
final _rules = <(ServiceHelpIntent, RegExp)>[
  (
    ServiceHelpIntent.accountDeletion,
    RegExp(r'탈퇴|계정.{0,8}삭제|데이터.{0,8}삭제|delete.{0,15}(account|data)', caseSensitive: false),
  ),
  (
    ServiceHelpIntent.inventoryCsv,
    RegExp(
      r'csv|엑셀|재고.{0,12}(가져|등록|업로드|입력|관리|파일)|재고표|인쇄|inventory.{0,12}(import|upload|file)|stock.{0,12}(import|upload|file)',
      caseSensitive: false,
    ),
  ),
  (
    ServiceHelpIntent.pharmacyApproval,
    RegExp(
      r'가입|승인|반려|면허|담당자|소속|신청|보완|approv|register|registration|pharmacist access',
      caseSensitive: false,
    ),
  ),
  (
    ServiceHelpIntent.location,
    RegExp(r'위치|주소|지도|주변|약국.{0,8}(찾|검색)|location|address|map|nearby', caseSensitive: false),
  ),
  (
    ServiceHelpIntent.inquiryRecords,
    RegExp(r'문의|응답|답변|기록|inquir|repl|response|history', caseSensitive: false),
  ),
  (
    ServiceHelpIntent.prescriptionScan,
    RegExp(r'촬영|인식|스캔|사진|ocr|scan|camera|photo', caseSensitive: false),
  ),
  (
    ServiceHelpIntent.language,
    RegExp(r'언어|영어|한국어|번역|language|english|korean|translation', caseSensitive: false),
  ),
  (
    ServiceHelpIntent.medicineSearch,
    RegExp(r'검색|약품명|제품명|함량|제형|search|product name|medicine name', caseSensitive: false),
  ),
];

// Only a topic identity is retained by callers; no original question is echoed,
// persisted, logged or sent to any network/AI service.
ServiceHelpIntent classifyServiceHelp(String input) {
  final text = String.fromCharCodes(
    input.runes.map((code) {
      if (code >= 0xff01 && code <= 0xff5e) return code - 0xfee0;
      return code == 0x3000 ? 0x20 : code;
    }),
  ).trim();
  if (_private.hasMatch(text)) return ServiceHelpIntent.private;
  if (_medical.hasMatch(text)) return ServiceHelpIntent.medical;
  if (_hours.hasMatch(text)) return ServiceHelpIntent.pharmacyHours;
  if (_live.hasMatch(text)) return ServiceHelpIntent.live;
  for (final (intent, pattern) in _rules) {
    if (pattern.hasMatch(text)) return intent;
  }
  return ServiceHelpIntent.unknown;
}

String serviceHelpAnswer(ServiceHelpIntent intent, {required bool english}) {
  for (final topic in serviceHelpTopics) {
    if (topic.intent == intent) return topic.answer(english);
  }
  return switch (intent) {
    ServiceHelpIntent.private =>
      english
          ? 'Please leave out personal details and prescription text. The original question is not kept in this conversation. Ask only about using YakRi.'
          : '개인정보·비밀번호·처방전 원문은 입력하지 마세요. 입력한 원문은 대화에 남기지 않습니다. 서비스 사용 방법만 질문해 주세요.',
    ServiceHelpIntent.medical =>
      english
          ? 'This guide cannot recommend medicines, diagnose symptoms, decide dosing or approve substitutions. Ask a pharmacist or clinician.'
          : '약 추천·증상 진단·복용량·대체약 판단은 이 안내에서 제공하지 않습니다. 약사·의료진에게 확인해 주세요.',
    ServiceHelpIntent.pharmacyHours =>
      english
          ? 'Check the regular hours published by the pharmacy. For holiday and temporary closures, contact the pharmacy before visiting.'
          : '약국이 공개한 영업시간을 확인할 수 있어요. 공휴일이나 임시 휴무는 방문 전에 약국에 확인해 주세요.',
    ServiceHelpIntent.live =>
      english
          ? 'This guide cannot check live stock or personal inquiry status. Open inquiry history for replies and check the pharmacy response time and expiry.'
          : '이 안내에서는 현재 재고나 개인 문의 상태를 조회하지 않습니다. 문의 기록에서 약국 응답과 응답 시각·만료 상태를 직접 확인해 주세요.',
    _ =>
      english
          ? 'No service topic matched. Ask about search, scanning, location, inquiries, pharmacy access, CSV, language or account deletion, or choose a question below.'
          : '사용 안내 항목을 찾지 못했어요. 검색·촬영·위치·문의 기록·담당자 승인·CSV·언어·탈퇴 중 궁금한 내용을 입력하거나 아래 질문을 선택해 주세요.',
  };
}
