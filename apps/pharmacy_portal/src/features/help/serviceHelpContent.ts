export type ServiceHelpLanguage = "ko" | "en";
export type ServiceHelpRoute =
  | "#/web"
  | "#/nearby"
  | "#/inbox"
  | "#/pharmacy-signup"
  | "#/pharmacy-workspace"
  | "#/delete-account";
export type ServiceHelpKey =
  | "medicine-search"
  | "prescription-scan"
  | "location"
  | "inquiry-records"
  | "pharmacy-approval"
  | "inventory-csv"
  | "language"
  | "account-deletion";
export type ServiceHelpTopic = {
  key: ServiceHelpKey;
  question: string;
  answer: string;
  action?: { label: string; route: ServiceHelpRoute };
};
export const SERVICE_HELP_CONTENT_VERSION = "2026-11-17";

const topics: Record<ServiceHelpLanguage, readonly ServiceHelpTopic[]> = {
  ko: [
    {
      key: "medicine-search",
      question: "약품은 어떻게 검색하나요?",
      answer:
        "약품명을 입력한 뒤 기준정보에 표시된 제품명·함량·제형을 직접 확인하고 선택해 주세요. 검색 결과가 없으면 이름이나 함량을 다시 확인해 주세요. 검색 결과는 복용 적합성이나 현재 약국 보유 여부를 뜻하지 않습니다.",
      action: { label: "약품명 검색 열기", route: "#/web" },
    },
    {
      key: "prescription-scan",
      question: "처방전 촬영은 어떻게 하나요?",
      answer:
        "약리 앱의 촬영 기능에서 약품명 후보를 확인·수정한 뒤 공식 제품을 직접 선택해 주세요. 촬영 결과가 처방이나 복용 지시를 대신하지는 않습니다. 이 도움말에는 처방전 사진이나 원문을 보내지 마세요.",
    },
    {
      key: "location",
      question: "위치 권한을 거절했어요",
      answer:
        "앱 또는 브라우저의 위치 권한 설정을 확인하거나, 주소·장소 검색으로 주변 약국을 찾아보세요. 위치를 허용하지 않았다는 이유로 주소 검색까지 사용할 수 없는 것은 아닙니다.",
      action: { label: "주변 약국 화면 열기", route: "#/nearby" },
    },
    {
      key: "inquiry-records",
      question: "문의와 응답 기록은 어디서 보나요?",
      answer:
        "문의를 보낸 계정으로 로그인한 뒤 내 문의에서 확인해 주세요. 응답의 확인 시각·만료 상태와 모의 응답 여부도 함께 살펴보세요. 이 도움말은 실시간 문의 상태나 현재 재고를 조회하지 않습니다.",
      action: { label: "내 문의 열기", route: "#/inbox" },
    },
    {
      key: "pharmacy-approval",
      question: "약국 담당자는 언제 승인되나요?",
      answer:
        "담당자 신청서와 면허·소속 증빙을 제출하면 검토 결과에 따라 업무 권한이 연결됩니다. 번호 입력만으로 약사 자격이 확인되거나 바로 승인되는 것은 아닙니다. 보완 요청을 받은 경우 내용을 수정해 다시 제출해 주세요.",
      action: { label: "약국 담당자 신청 열기", route: "#/pharmacy-signup" },
    },
    {
      key: "inventory-csv",
      question: "재고 CSV는 어떻게 가져오나요?",
      answer:
        "승인된 소속 약국 계정으로 약국 업무의 재고 관리에 들어가세요. UTF-8 CSV의 약품코드·약품명·재고수량·단위·기준시각을 확인하고, 미리보기를 검토한 뒤 명시적으로 반영합니다. 한 번에 1MB·500품목까지이며, 로컬 전용 모의 코드는 운영 기준정보와 다릅니다. 인쇄 재고표는 JPG·PNG 사진으로 가져와 브라우저 안에서 인식할 수 있어요. 초안의 5개 항목을 원본과 대조하고 누락된 단위·기준시각은 직접 입력한 뒤 검증·반영해 주세요. OCR은 제품코드·단위·기준시각을 추정하지 않습니다.",
      action: { label: "약국 업무 열기", route: "#/pharmacy-workspace" },
    },
    {
      key: "language",
      question: "한국어·영어는 어디서 바꾸나요?",
      answer:
        "웹은 상단 내 정보의 설정에서, 앱은 설정의 언어 옵션에서 한국어·영어 또는 기기 설정에 맞는 옵션을 확인해 주세요. 이 도움말에서는 기기나 계정 설정을 자동으로 바꾸지 않습니다.",
    },
    {
      key: "account-deletion",
      question: "계정과 데이터는 어떻게 삭제하나요?",
      answer:
        "계정 및 데이터 삭제 화면에서 본인 확인과 삭제 범위를 확인한 뒤 직접 진행해 주세요. 도움말에서 질문을 선택하는 것만으로 계정이나 문의가 삭제되지는 않습니다.",
      action: {
        label: "계정 및 데이터 삭제 안내 열기",
        route: "#/delete-account",
      },
    },
  ],
  en: [
    {
      key: "medicine-search",
      question: "How do I search for a medicine?",
      answer:
        "Enter a medicine name, then check and select the exact product, strength and dosage form shown in the catalog. If there are no results, check the name and strength again. A catalog result does not establish suitability for you or current pharmacy stock.",
      action: { label: "Open medicine search", route: "#/web" },
    },
    {
      key: "prescription-scan",
      question: "How do I scan a prescription?",
      answer:
        "Use the scan feature in the YakRi app. Review and correct the extracted names, then select the exact catalog products yourself. A scan does not replace a prescription or instructions from a professional. Do not send prescription images or text to this help panel.",
    },
    {
      key: "location",
      question: "I denied location permission",
      answer:
        "Check location permission in your app or browser settings, or use an address or place search to find nearby pharmacies. You can use address search without sharing your current location.",
      action: { label: "Open nearby pharmacies", route: "#/nearby" },
    },
    {
      key: "inquiry-records",
      question: "Where are my inquiries and replies?",
      answer:
        "Sign in with the account that sent the inquiry and open My inquiries. Check the reply time, expiry and whether it is a simulated reply. This help panel does not look up live inquiry status or current inventory.",
      action: { label: "Open my inquiries", route: "#/inbox" },
    },
    {
      key: "pharmacy-approval",
      question: "When is pharmacy access approved?",
      answer:
        "Submit the staff application and license/affiliation evidence. Work access is connected after review. Entering a number alone does not verify a pharmacist or grant approval. If more information is requested, correct and resubmit the application.",
      action: {
        label: "Open pharmacy application",
        route: "#/pharmacy-signup",
      },
    },
    {
      key: "inventory-csv",
      question: "How do I import inventory CSV?",
      answer:
        "Sign in with an approved pharmacy assignment and open inventory management in Pharmacy workspace. Check the UTF-8 CSV product code, exact name, quantity, unit and stock timestamp, review the preview, then confirm explicitly. The limit is 1MB and 500 products per import. Local mock codes are different from the production catalog. Printed stock sheets can be read from JPG/PNG images inside your browser. Review all five draft fields against the original, enter missing units and stock timestamps yourself, then validate and confirm. OCR does not infer product mappings, units or timestamps.",
      action: {
        label: "Open pharmacy workspace",
        route: "#/pharmacy-workspace",
      },
    },
    {
      key: "language",
      question: "Where can I change the language?",
      answer:
        "On the web, open Settings under My account. In the app, use Settings and Language. Check the available Korean, English and device-language options. This help panel does not change account or device settings automatically.",
    },
    {
      key: "account-deletion",
      question: "How can I delete my account and data?",
      answer:
        "Open account and data deletion, verify your identity and review the deletion scope before proceeding yourself. Selecting a help question does not delete an account or inquiry.",
      action: {
        label: "Open account deletion information",
        route: "#/delete-account",
      },
    },
  ],
};
export const serviceHelpCopy = {
  ko: {
    title: "서비스 이용 도움말",
    subtitle: "사용 방법을 질문하거나 아래 항목을 선택해 주세요.",
    scope:
      "서비스 사용 안내만 제공합니다. 증상·복용량 상담은 약사·의료진에게 확인해 주세요. 개인정보·처방전 원문은 입력하지 마세요. 질문은 기기 안에서 분류하며 외부로 전송하지 않습니다.",
    welcome:
      "어떤 사용 방법이 궁금하신가요? 사용 방법을 입력하거나 아래 질문을 선택해 주세요.",
    topics: "자주 묻는 질문",
    conversation: "선택한 질문과 안내",
    close: "도움말 닫기",
    reset: "대화 지우기",
    you: "선택한 질문",
    answer: "이용 안내",
    version: "안내 기준",
  },
  en: {
    title: "Service help",
    subtitle: "Ask about using YakRi or choose a topic below.",
    scope:
      "Service instructions only. Ask a pharmacist or clinician about symptoms or dosing. Do not enter personal details or prescription text. Questions are matched on this device without being sent to a server.",
    welcome: "What would you like help with? Choose a question below.",
    topics: "Frequently asked questions",
    conversation: "Selected questions and guidance",
    close: "Close help",
    reset: "Clear conversation",
    you: "Selected question",
    answer: "Service guidance",
    version: "Content date",
  },
} as const;
export function serviceHelpTopics(
  language: ServiceHelpLanguage = "ko",
): readonly ServiceHelpTopic[] {
  return topics[language === "en" ? "en" : "ko"];
}
export function findServiceHelpTopic(
  key: string,
  language: ServiceHelpLanguage = "ko",
): ServiceHelpTopic | undefined {
  return serviceHelpTopics(language).find((topic) => topic.key === key);
}
