import { expect, it } from "vitest";
import {
  confirmedPrintedInventoryCsv,
  parsePrintedInventoryText,
} from "./printedInventory";
import { parseInventoryCsv } from "./inventoryRepository";

it("extracts explicit columns preserving exact codes, names and units but never infers timestamps", () => {
  const rows = parsePrintedInventoryText(
    "약품코드  약품명  재고수량  단위\n001  시험약 500mg  1,200  정\nABC-123 | Second medicine 20mg | 0 | box",
  );
  expect(rows).toEqual([
    {
      product_code: "001",
      display_name: "시험약 500mg",
      quantity: "1200",
      unit: "정",
      as_of: "",
    },
    {
      product_code: "ABC-123",
      display_name: "Second medicine 20mg",
      quantity: "0",
      unit: "box",
      as_of: "",
    },
  ]);
});
it("does not use dosage as stock or guess missing units or identifiers", () => {
  expect(
    parsePrintedInventoryText(
      "Paracetamol 500mg\n001 약품 10\n001 약품 -1 정\n001 약품 1.5 정\n2026-11-17 약품 10 정",
    ),
  ).toEqual([]);
});
it("excludes obvious personal and prescription lines instead of showing raw OCR text", () => {
  expect(
    parsePrintedInventoryText(
      "001 환자명 김시험 10 정\n002 patient test 10 box\n003 정상약품 10 정",
    ),
  ).toHaveLength(1);
});
it("requires complete reviewed fields and a timezone before preparing CSV", () => {
  const row = {
    product_code: "001",
    display_name: "시험약",
    quantity: "10",
    unit: "정",
    as_of: "",
  };
  expect(() => confirmedPrintedInventoryCsv([row])).toThrow();
  expect(() =>
    confirmedPrintedInventoryCsv([{ ...row, as_of: "2026-11-17T12:30" }])
  ).toThrow(/시간대/);
  expect(() =>
    confirmedPrintedInventoryCsv([{
      ...row,
      quantity: "-1",
      as_of: "2026-11-17T12:30:00+09:00",
    }])
  ).toThrow(/정수/);
  expect(() => confirmedPrintedInventoryCsv([])).toThrow();
});
it("encodes only the five reviewed fields and round-trips quoting to the strict parser", () => {
  const row = {
    product_code: "001",
    display_name: '시험약 "한글", 500mg',
    quantity: "0",
    unit: "정",
    as_of: "2026-11-17T12:30:00+09:00",
  };
  const csv = confirmedPrintedInventoryCsv([row]);
  expect(parseInventoryCsv(csv)).toEqual([row]);
});

it("extracts the actual local-engine synthetic OCR output without inventing a timestamp", () => {
  const files = import.meta.glob<string>(
    "../../../../../data/samples/printed_inventory_20261117/*.ocr.txt",
    { query: "?raw", import: "default", eager: true },
  );
  const synthetic = Object.entries(files).find(([name]) =>
    name.endsWith("synthetic_stock_print.ocr.txt")
  )?.[1];
  expect(synthetic).toBeTruthy();
  const rows = parsePrintedInventoryText(synthetic!);
  expect(rows).toEqual([
    {
      product_code: "QA-PRINT-001",
      display_name: "Synthetic stock item A",
      quantity: "12",
      unit: "tablets",
      as_of: "",
    },
    {
      product_code: "QA-PRINT-002",
      display_name: "Synthetic stock item B",
      quantity: "0",
      unit: "capsules",
      as_of: "",
    },
  ]);
  expect(() => confirmedPrintedInventoryCsv(rows)).toThrow();
});
it("does not turn the public template OCR with missing unit/time into stock-ready rows", () => {
  const files = import.meta.glob<string>(
    "../../../../../data/samples/printed_inventory_20261117/*.ocr.txt",
    { query: "?raw", import: "default", eager: true },
  );
  const publicText = Object.entries(files).find(([name]) =>
    name.endsWith("public_template_print.ocr.txt")
  )?.[1];
  expect(publicText).toContain("PH-OTC-001");
  expect(parsePrintedInventoryText(publicText!)).toEqual([]);
});
