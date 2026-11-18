import { expect, it } from "vitest";
import { classifyServiceHelp, serviceHelpResponse } from "./serviceHelpIntent";
it.each([
  ["재고 CSV는 어디서 올려요?", "inventory-csv"],
  ["재고표 사진 인식 방법", "inventory-csv"],
  ["문의 답변 기록 보고 싶어", "inquiry-records"],
  ["약국 가입 반려 후 보완은 어떻게 해요", "pharmacy-approval"],
  ["사진 촬영 방법", "prescription-scan"],
  ["위치 권한 거절했어요", "location"],
  ["영어로 바꾸고 싶어", "language"],
  ["계정 삭제 방법", "account-deletion"],
  ["제품명 검색 어떻게 해요", "medicine-search"],
  ["How to upload inventory CSV?", "inventory-csv"],
  ["Where are my inquiry replies?", "inquiry-records"],
  ["   ", "unknown"],
  ["<script>alert(1)</script>", "unknown"],
  ["검색해서 두통 약 추천해줘", "medical"],
  ["Can I take 2 tablets?", "medical"],
  ["지금 재고 있어요?", "live"],
  ["Current stock please", "live"],
  ["제 이메일은 qa@example.com 문의", "private"],
  ["전화 010-1234-5678", "private"],
])("routes %s without a network model", (text, expected) => {
  expect(classifyServiceHelp(text)).toBe(expected);
});
it("uses only curated responses and local allowlisted actions", () => {
  const intents = [
    "medical",
    "private",
    "live",
    "unknown",
    "inventory-csv",
  ] as const;
  for (const lang of ["ko", "en"] as const) {
    for (const key of intents) {
      const response = serviceHelpResponse(key, lang);
      expect(response.answer.length).toBeGreaterThan(10);
      if (response.action) expect(response.action.route).toMatch(/^#\//);
    }
  }
});
