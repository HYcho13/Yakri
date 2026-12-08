import {
  sharedSupabaseClient,
  withDeadline,
} from "../../services/supabaseClient";
import type { SupabaseClient } from "@supabase/supabase-js";
export const inventoryCsvHeader = "약품코드,약품명,재고수량,단위,재고기준시각";
export const inventoryTemplateUrl = `data:text/csv;charset=utf-8,${
  encodeURIComponent("\ufeff" + inventoryCsvHeader + "\r\n")
}`;
export type InventoryCommitResult = {
  applied_count: number;
  already_applied: boolean;
};
export type InventoryRow = {
  product_code: string;
  display_name: string;
  quantity: number;
  unit: string;
  as_of: string;
  source_type?: string;
  is_stale?: boolean;
};
export type InventoryPreview = {
  batch_id: string | null;
  rows: InventoryRow[];
  errors: { row: number; message: string }[];
  count: number;
  source_type: string;
};
export interface InventoryRepository {
  pharmacies(): Promise<{ pharmacy_id: string; display_name: string }[]>;
  list(
    id: string,
    search: string,
    offset: number,
  ): Promise<{ rows: InventoryRow[]; total: number }>;
  prepare(id: string, text: string): Promise<InventoryPreview>;
  mysql(id: string): Promise<InventoryPreview>;
  commit(batch: string): Promise<InventoryCommitResult>;
}
export function parseInventoryCsv(text: string): Record<string, string>[] {
  if (new TextEncoder().encode(text).length > 1048576) {
    throw Error("CSV는1MB 이하로 선택해 주세요.");
  }
  text = text.replace(/^\uFEFF/, "").replace(/\r\n/g, "\n").replace(
    /\r/g,
    "\n",
  );
  const table: string[][] = [];
  let row: string[] = [], cell = "", quoted = false, closed = false;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (quoted) {
      if (c === '"') {
        if (text[i + 1] === '"') {
          cell += '"';
          i++;
        } else {
          quoted = false;
          closed = true;
        }
      } else cell += c;
    } else if (c === "," || c === "\n") {
      row.push(cell);
      cell = "";
      closed = false;
      if (c === "\n") {
        table.push(row);
        row = [];
      }
    } else if (c === '"') {
      if (cell.length || closed) throw Error("CSV 따옴표를 확인해 주세요.");
      quoted = true;
    } else {
      if (closed) throw Error("CSV 구분자를 확인해 주세요.");
      cell += c;
    }
  }
  if (quoted) throw Error("CSV 따옴표를 확인해 주세요.");
  row.push(cell);
  table.push(row);
  const aliases: Record<string, string> = {
    "약품코드": "product_code",
    "약품명": "display_name",
    "재고수량": "quantity",
    "단위": "unit",
    "재고기준시각": "as_of",
    product_code: "product_code",
    display_name: "display_name",
    quantity: "quantity",
    unit: "unit",
    as_of: "as_of",
  };
  const headers = table.shift()!.map((v) => aliases[v.trim()]);
  if (
    headers.length !== 5 || headers.some((v) => !v) ||
    new Set(headers).size !== 5
  ) throw Error("양식의5개 열만 사용하고 개인정보 열은 제외해 주세요.");
  const result: Record<string, string>[] = [];
  for (const [n, r] of table.entries()) {
    if (r.every((v) => !v.trim())) continue;
    if (r.length !== 5) throw Error(`${n + 2}행의 열 개수를 확인해 주세요.`);
    result.push(Object.fromEntries(headers.map((h, i) => [h, r[i].trim()])));
    if (result.length > 500) {
      throw Error("한 번에500품목까지 가져올 수 있어요.");
    }
  }
  if (!result.length) throw Error("반영할 재고 행이 없어요.");
  return result;
}
export function createInventoryRepository(): InventoryRepository | null {
  const url = import.meta.env.VITE_SUPABASE_URL?.trim(),
    key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
  return url && key
    ? new SupabaseInventoryRepository(sharedSupabaseClient(url, key))
    : null;
}
export class SupabaseInventoryRepository implements InventoryRepository {
  constructor(private readonly client: SupabaseClient) {}
  private async rpc(name: string, params: Record<string, unknown> = {}) {
    const { data, error } = await withDeadline(
      Promise.resolve(this.client.rpc(name, params)),
    );
    if (error) {
      throw Error(
        error.code === "42501"
          ? "이 약국의 재고 관리 권한과 로그인 상태를 확인해 주세요."
          : error.code === "PT409" || error.code === "40001"
          ? "다른 작업에서 재고가 바뀌었어요. 다시 검증해 주세요."
          : "재고를 처리하지 못했어요. 파일·기준정보·연결을 확인해 주세요.",
      );
    }
    return data;
  }
  pharmacies() {
    return this.rpc("inventory_pharmacies");
  }
  list(id: string, search: string, offset: number) {
    return this.rpc("inventory_list", {
      selected_pharmacy_id: id,
      search_text: search,
      page_offset: offset,
    });
  }
  prepare(id: string, text: string) {
    return this.rpc("inventory_prepare", {
      selected_pharmacy_id: id,
      items: parseInventoryCsv(text),
      source_kind: "csv",
    });
  }
  async mysql(id: string) {
    const { data, error } = await withDeadline(
      this.client.functions.invoke("inventory-source", {
        body: { pharmacy_id: id },
      }),
    );
    if (error) {
      throw Error(
        "MySQL 모의 연동 서버 설정·연결을 확인해 주세요. CSV 가져오기는 별도로 이용할 수 있어요.",
      );
    }
    return data as InventoryPreview;
  }
  async commit(batch: string) {
    const result = await this.rpc("inventory_commit", { target_batch: batch });
    if (
      !result || !Number.isInteger(result.applied_count) ||
      result.applied_count < 0 || typeof result.already_applied !== "boolean"
    ) {
      throw Error(
        "반영 결과를 확인하지 못했어요. 최신 재고를 다시 조회해 주세요.",
      );
    }
    return result as InventoryCommitResult;
  }
}
