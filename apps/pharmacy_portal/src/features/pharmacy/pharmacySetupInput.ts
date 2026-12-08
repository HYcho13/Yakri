import type { SetupFields } from "./pharmacySetupRepository";

const labels = new Map<string, keyof SetupFields | "name">(
  [
    ["약국명", "name"],
    ["주소", "address"],
    ["약국주소", "address"],
    ["대표전화", "phone"],
    ["전화번호", "phone"],
    ["영업시간", "hours"],
    ["재고파일", "inventory_source"],
  ] as const,
);

export function parsePharmacySetup(
  text: string,
  pharmacyName: string,
  base: SetupFields,
) {
  const fields = { ...base };
  const seen = new Set<string>();
  let ignored = 0;
  for (const line of text.split(/\r?\n/)) {
    if (!line.trim()) continue;
    const match = line.match(/^\s*([^:：]+)[:：]\s*(.*?)\s*$/);
    const label = match?.[1].replace(/\s+/g, "") ?? "";
    const field = labels.get(label);
    const value = match?.[2];
    if (!field || !value) {
      ignored++;
      continue;
    }
    if (seen.has(field)) {
      throw new Error(
        "같은 항목이 여러 번 입력됐어요. 항목마다 한 줄로 적어 주세요.",
      );
    }
    seen.add(field);
    if (field === "name") {
      if (value.replace(/\s+/g, "") !== pharmacyName.replace(/\s+/g, "")) {
        throw new Error("붙여넣은 약국명이 선택한 약국과 달라요.");
      }
    } else if (field === "inventory_source") {
      if (/^(CSV|있음)$/i.test(value)) fields.inventory_source = "csv";
      else if (/^(없음|준비 중|준비중)$/i.test(value)) {
        fields.inventory_source = "pending";
      } else ignored++;
    } else if (field === "phone") {
      if (value.length > 24 || !/^[+0-9() -]+$/.test(value)) {
        throw new Error("대표전화는 24자 이내의 전화번호로 입력해 주세요.");
      }
      fields.phone = value;
    } else {
      if (value.length > 240) {
        throw new Error("주소와 영업시간은 항목당 240자까지 입력할 수 있어요.");
      }
      fields[field] = value;
    }
  }
  return { fields, ignored };
}
