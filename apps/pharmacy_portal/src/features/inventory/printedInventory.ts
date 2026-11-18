import { inventoryCsvHeader } from "./inventoryRepository";

export type PrintedInventoryDraft = {
  product_code: string;
  display_name: string;
  quantity: string;
  unit: string;
  as_of: string;
};
export const emptyPrintedInventoryRow = (): PrintedInventoryDraft => ({
  product_code: "",
  display_name: "",
  quantity: "",
  unit: "",
  as_of: "",
});
const sensitive =
  /환자|주민등록|생년월일|전화번호|처방전|patient|prescription|\b[\w.+-]+@[\w.-]+\.[a-z]{2,}\b|\d{6}[- ]\d{7}/i;
const code = /^(?:\d{3,14}|[A-Za-z][A-Za-z0-9._-]{1,31})$/;
const integer = /^(?:0|[1-9]\d*|[1-9]\d{0,2}(?:,\d{3})+)$/;

/** Conservative row extraction. Never infer a product mapping, unit, timestamp or balance. */
export function parsePrintedInventoryText(
  text: string,
): PrintedInventoryDraft[] {
  if (text.length > 100000) {
    throw Error("인식 결과가 너무 길어요. 재고 표만 잘라 다시 선택해 주세요.");
  }
  const rows: PrintedInventoryDraft[] = [];
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim();
    if (!line || sensitive.test(line)) continue;
    const parts = line.replace(/^\|\s*|\s*\|$/g, "").split(/\s*\|\s*|\t+| {2,}/)
      .map((v) => v.trim());
    if (
      parts.length >= 4 && code.test(parts[0]) && integer.test(parts[2]) &&
      /^[가-힣A-Za-z]{1,12}$/.test(parts[3])
    ) {
      rows.push({
        product_code: parts[0],
        display_name: parts[1],
        quantity: parts[2].replaceAll(",", ""),
        unit: parts[3],
        as_of: "",
      });
    } else {
      const match =
        /^(\S+)\s+(.+?)\s+((?:\d{1,3}(?:,\d{3})+|\d+))\s+([가-힣A-Za-z]{1,12})$/
          .exec(line);
      if (
        match && code.test(match[1]) && integer.test(match[3]) &&
        !/약품명|product|description/i.test(match[2])
      ) {
        rows.push({
          product_code: match[1],
          display_name: match[2],
          quantity: match[3].replaceAll(",", ""),
          unit: match[4],
          as_of: "",
        });
      }
    }
    if (rows.length > 500) throw Error("한 번에 500품목까지 확인할 수 있어요.");
  }
  return rows;
}

/** Encode only the five user-reviewed fields; server catalog and time checks still apply. */
export function confirmedPrintedInventoryCsv(
  rows: PrintedInventoryDraft[],
): string {
  if (!rows.length || rows.length > 500) {
    throw Error("1~500품목의 확인한 재고를 입력해 주세요.");
  }
  const quote = (value: string) => `"${value.replaceAll('"', '""')}"`;
  const lines = rows.map((row, index) => {
    const values = [
      row.product_code,
      row.display_name,
      row.quantity,
      row.unit,
      row.as_of,
    ].map((v) => v.trim());
    if (
      values.some((v) => !v || v.includes("\n") || v.includes("\r")) ||
      sensitive.test(values.join(" "))
    ) {
      throw Error(
        `${index + 1}행의 5개 항목을 확인하고 개인정보는 제외해 주세요.`,
      );
    }
    if (
      !/^(?:0|[1-9]\d*)$/.test(values[2]) ||
      !Number.isSafeInteger(Number(values[2]))
    ) {
      throw Error(`${index + 1}행의 재고수량은 0 이상의 정수로 입력해 주세요.`);
    }
    if (
      !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(?::\d{2}(?:\.\d+)?)?(?:Z|[+-]\d{2}:\d{2})$/
        .test(values[4]) || !Number.isFinite(Date.parse(values[4]))
    ) {
      throw Error(
        `${index + 1}행의 기준시각에 날짜·시간·시간대를 입력해 주세요.`,
      );
    }
    return values.map(quote).join(",");
  });
  return [inventoryCsvHeader, ...lines].join("\r\n");
}
