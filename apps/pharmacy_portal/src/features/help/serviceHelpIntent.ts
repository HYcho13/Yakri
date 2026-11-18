import {
  findServiceHelpTopic,
  type ServiceHelpKey,
  type ServiceHelpLanguage,
  type ServiceHelpTopic,
} from "./serviceHelpContent";

export type HelpIntent =
  | ServiceHelpKey
  | "medical"
  | "private"
  | "live"
  | "unknown";

const rules: readonly [ServiceHelpKey, RegExp][] = [
  [
    "account-deletion",
    /탈퇴|계정.{0,8}삭제|데이터.{0,8}삭제|delete.{0,15}(account|data)/i,
  ],
  [
    "inventory-csv",
    /csv|엑셀|재고.{0,12}(가져|등록|업로드|입력|관리|파일)|재고표|인쇄|inventory.{0,12}(import|upload|file)|stock.{0,12}(import|upload|file)/i,
  ],
  [
    "pharmacy-approval",
    /가입|승인|반려|면허|담당자|소속|신청|보완|approv|register|registration|pharmacist access/i,
  ],
  [
    "location",
    /위치|주소|지도|주변|약국.{0,8}(찾|검색)|location|address|map|nearby/i,
  ],
  ["inquiry-records", /문의|응답|답변|기록|inquir|repl|response|history/i],
  ["prescription-scan", /촬영|인식|스캔|사진|ocr|scan|camera|photo/i],
  ["language", /언어|영어|한국어|번역|language|english|korean|translation/i],
  [
    "medicine-search",
    /검색|약품명|제품명|함량|제형|search|product name|medicine name/i,
  ],
];

/** Local routing only: no generation, persistence, telemetry, or network request. */
export function classifyServiceHelp(input: string): HelpIntent {
  const text = input.normalize("NFKC").trim().slice(0, 200);
  if (!text) return "unknown";
  if (
    /[\w.+-]+@[\w.-]+\.[A-Za-z]{2,}|\d{6}\s*[-–]\s*\d{7}|01[016789][\s-]?\d{3,4}[\s-]?\d{4}|비밀번호\s*[:=]|password\s*[:=]/i
      .test(text)
  ) return "private";
  if (
    /추천|복용량|몇\s*(알|정)|먹어|먹을|먹어도|부작용|증상|진단|대체약|같이.{0,5}복용|효능|약.{0,6}효과|dose|dosage|recommend|symptom|diagnos|side\s*effect|take.{0,15}(pill|tablet|medicine)/i
      .test(text)
  ) return "medical";
  if (
    /(지금|현재|실시간|오늘).{0,20}(재고|보유|몇\s*개|내\s*문의|응답\s*상태)|(재고|보유).{0,10}(있어|있나|있니|있나요|알려|조회)|current stock|in stock|my inquiry status/i
      .test(text)
  ) return "live";
  return rules.find(([, pattern]) => pattern.test(text))?.[0] ?? "unknown";
}

export function serviceHelpResponse(
  intent: HelpIntent,
  language: ServiceHelpLanguage,
): ServiceHelpTopic {
  const topic = findServiceHelpTopic(intent, language);
  if (topic) return topic;
  const english = language === "en";
  const fallback = {
    private: english
      ? "Please leave out personal details and prescription text. The original question is not kept in this conversation. Ask only about using YakRi."
      : "개인정보·비밀번호·처방전 원문은 입력하지 마세요. 입력한 원문은 대화에 남기지 않습니다. 서비스 사용 방법만 질문해 주세요.",
    medical: english
      ? "This guide cannot recommend medicines, diagnose symptoms, decide dosing or approve substitutions. Ask a pharmacist or clinician. For app instructions, choose a topic below."
      : "약 추천·증상 진단·복용량·대체약 판단은 이 안내에서 제공하지 않습니다. 약사·의료진에게 확인해 주세요. 앱 사용 방법은 아래 질문에서 확인할 수 있어요.",
    live: english
      ? "This guide cannot check live stock or personal inquiry status. Open My inquiries for replies and check the pharmacy response time and expiry."
      : "이 안내에서는 현재 재고나 개인 문의 상태를 조회하지 않습니다. 내 문의에서 약국 응답과 응답 시각·만료 상태를 직접 확인해 주세요.",
    unknown: english
      ? "I could not match that to a service topic. Ask about search, scanning, location, inquiries, pharmacy access, CSV, language or account deletion, or choose a question below."
      : "사용 안내 항목을 찾지 못했어요. 검색·촬영·위치·문의 기록·담당자 승인·CSV·언어·탈퇴 중 궁금한 내용을 입력하거나 아래 질문을 선택해 주세요.",
  };
  const key = intent as keyof typeof fallback;
  return {
    key: "medicine-search",
    question: english ? "Service question" : "서비스 안내 질문",
    answer: fallback[key] ?? fallback.unknown,
    ...(intent === "live"
      ? {
        action: {
          label: english ? "Open my inquiries" : "내 문의 열기",
          route: "#/inbox" as const,
        },
      }
      : {}),
  };
}
