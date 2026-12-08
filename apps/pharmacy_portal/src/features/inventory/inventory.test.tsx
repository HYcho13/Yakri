// @vitest-environment jsdom
import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { InventoryPanel } from "./InventoryPanel";
import {
  type InventoryRepository,
  inventoryTemplateUrl,
  parseInventoryCsv,
} from "./inventoryRepository";
afterEach(cleanup);
it("accepts the branch-scoped public sample converter files", () => {
  const files = import.meta.glob<string>(
    "../../../../../data/samples/generated/database_sample_v2_20261117/*.demo.csv",
    { query: "?raw", import: "default", eager: true },
  );
  expect(Object.keys(files)).toHaveLength(7);
  const rows = Object.values(files).flatMap((text) => parseInventoryCsv(text));
  expect(rows).toHaveLength(9);
  expect(
    rows.every((row) =>
      row.product_code.startsWith("qa-sample-v2-") && row.unit === "개"
    ),
  ).toBe(true);
  expect(rows.reduce((sum, row) => sum + Number(row.quantity), 0)).toBe(1516);
});
it("preserves codes and quoted names but rejects privacy fields and broken CSV", () => {
  const header = "약품코드,약품명,재고수량,단위,재고기준시각";
  expect(
    parseInventoryCsv(
      `\ufeff${header}\r\n001,"제품, 이름",0,정,2026-11-17T09:00:00+09:00`,
    )[0],
  ).toMatchObject({
    product_code: "001",
    display_name: "제품, 이름",
    quantity: "0",
  });
  for (
    const text of [
      `${header},환자명\n1,제품,1,정,시각,이름`,
      `${header}\n1,제품,1`,
      `${header}\n1,"이름,1,정,시각`,
    ]
  ) expect(() => parseInventoryCsv(text)).toThrow();
  expect(() =>
    parseInventoryCsv(
      `${header}\n${Array(501).fill("1,제품,1,정,시각").join("\n")}`,
    )
  ).toThrow();
});
it("preview is read-only until explicit confirmation and blocks duplicate clicks", async () => {
  let release!: () => void;
  const commit = vi.fn(() =>
    new Promise<{ applied_count: number; already_applied: boolean }>((r) => {
      release = () => r({ applied_count: 1, already_applied: false });
    })
  );
  const repo: InventoryRepository = {
    pharmacies: async () => [{ pharmacy_id: "p", display_name: "시험약국" }],
    list: async () => ({ rows: [], total: 0 }),
    prepare: vi.fn(),
    mysql: async () => ({
      batch_id: "batch",
      count: 1,
      errors: [],
      source_type: "mysql_demo",
      rows: [{
        product_code: "001",
        display_name: "시험 제품",
        quantity: 10,
        unit: "정",
        as_of: "2026-11-17T00:00:00Z",
      }],
    }),
    commit,
  };
  render(<InventoryPanel repository={repo} enableMysqlDemo />);
  await screen.findByText("시험약국");
  const importButton = screen.getByRole("button", {
    name: "MySQL 모의 DB 가져오기",
  }) as HTMLButtonElement;
  await waitFor(() => expect(importButton.disabled).toBe(false));
  fireEvent.click(importButton);
  const confirm = await screen.findByText("확인한 재고 반영");
  expect(commit).not.toHaveBeenCalled();
  fireEvent.click(confirm);
  fireEvent.click(confirm);
  expect(commit).toHaveBeenCalledTimes(1);
  expect((screen.getByText("다음50품목") as HTMLButtonElement).disabled).toBe(
    true,
  );
  expect((screen.getByRole("textbox") as HTMLInputElement).disabled).toBe(true);
  release();
  await waitFor(() =>
    expect(screen.queryByText("확인한 재고 반영")).toBeNull()
  );
  await screen.findByText(
    "1품목을 반영했어요. 최신 목록과 기준시각을 확인해 주세요.",
  );
});
it("unassigned staff cannot import stock", async () => {
  const repo: InventoryRepository = {
    pharmacies: async () => [],
    list: vi.fn(),
    prepare: vi.fn(),
    mysql: vi.fn(),
    commit: vi.fn(),
  };
  render(<InventoryPanel repository={repo} />);
  await screen.findByText("재고를 관리할 수 있는 승인된 소속 약국이 없어요.");
  expect(screen.queryByText("MySQL 모의 DB 가져오기")).toBeNull();
  expect(repo.list).not.toHaveBeenCalled();
});

it("download template contains only headers and cannot zero inventory", () => {
  const csv = decodeURIComponent(inventoryTemplateUrl.split(",")[1]);
  expect(csv.trim().split(/\r?\n/)).toHaveLength(1);
  expect(() => parseInventoryCsv(csv)).toThrow("반영할 재고 행이 없어요.");
});

function selectedCsv(name = "selected.csv") {
  const text =
    "약품코드,약품명,재고수량,단위,재고기준시각\n001,시험 제품,10,정,2026-11-17T00:00:00Z";
  const file = new File([text], name, { type: "text/csv" });
  Object.defineProperty(file, "arrayBuffer", {
    value: async () => new TextEncoder().encode(text).buffer,
  });
  return file;
}
function fileRepo(invalid = false): InventoryRepository {
  return {
    pharmacies: async () => [{ pharmacy_id: "p", display_name: "시험약국" }],
    list: vi.fn(async () => ({ rows: [], total: 0 })),
    prepare: vi.fn(async () => ({
      batch_id: invalid ? null : "batch",
      count: invalid ? 0 : 1,
      errors: invalid
        ? [{ row: 1, message: "현재 기준정보에 없는 약품코드예요" }]
        : [],
      source_type: "csv",
      rows: invalid ? [] : [{
        product_code: "001",
        display_name: "시험 제품",
        quantity: 10,
        unit: "정",
        as_of: "2026-11-17T00:00:00Z",
      }],
    })),
    mysql: vi.fn(),
    commit: vi.fn(async () => ({ applied_count: 1, already_applied: false })),
  };
}
it("keeps the selected filename when a file is rejected and supports selecting the same file again", async () => {
  const repo = fileRepo(true);
  render(<InventoryPanel repository={repo} />);
  await screen.findByText("시험약국");
  const input = screen.getByLabelText<HTMLInputElement>("재고 CSV");
  await waitFor(() => expect(input.disabled).toBe(false));
  const file = selectedCsv("branch_1.demo.csv");
  fireEvent.change(input, { target: { files: [file] } });
  await screen.findByText("1행을 확인해 주세요");
  expect(screen.getByLabelText("선택한 파일").textContent).toBe(
    "branch_1.demo.csv",
  );
  expect(screen.queryByText("반영 전 확인 · 0품목")).toBeNull();
  expect(screen.getByRole("list", { name: "파일 검증 오류" }).textContent)
    .toContain("현재 기준정보");
  fireEvent.change(input, { target: { files: [file] } });
  await waitFor(() => expect(repo.prepare).toHaveBeenCalledTimes(2));
  expect(screen.getByLabelText("선택한 파일").textContent).toBe(
    "branch_1.demo.csv",
  );
});
it("inventory refresh and search cannot discard a ready preview", async () => {
  const repo = fileRepo();
  render(<InventoryPanel repository={repo} />);
  await screen.findByText("시험약국");
  fireEvent.change(screen.getByLabelText("재고 CSV"), {
    target: { files: [selectedCsv()] },
  });
  await screen.findByText("확인한 재고 반영");
  fireEvent.click(screen.getByText("재고 새로고침"));
  await waitFor(() => expect(repo.list).toHaveBeenCalledTimes(2));
  fireEvent.change(screen.getByRole("textbox"), { target: { value: "시험" } });
  fireEvent.click(screen.getByText("검색"));
  await waitFor(() => expect(repo.list).toHaveBeenCalledTimes(3));
  expect(screen.getByLabelText("선택한 파일").textContent).toBe("selected.csv");
  expect((screen.getByText("확인한 재고 반영") as HTMLButtonElement).disabled)
    .toBe(false);
  fireEvent.click(screen.getByText("선택 해제"));
  expect(screen.queryByText("확인한 재고 반영")).toBeNull();
  expect(screen.queryByLabelText("선택한 파일")).toBeNull();
  expect(repo.commit).not.toHaveBeenCalled();
});
it("clears private preview on backgrounding and ignores a late import result", async () => {
  const repo = fileRepo();
  let release!: (
    value: Awaited<ReturnType<InventoryRepository["prepare"]>>,
  ) => void;
  repo.prepare = vi.fn(() =>
    new Promise<Awaited<ReturnType<InventoryRepository["prepare"]>>>(
      (resolve) => {
        release = resolve;
      },
    )
  );
  render(<InventoryPanel repository={repo} />);
  await screen.findByText("시험약국");
  fireEvent.change(screen.getByLabelText("재고 CSV"), {
    target: { files: [selectedCsv()] },
  });
  await waitFor(() => expect(repo.prepare).toHaveBeenCalled());
  const original = Object.getOwnPropertyDescriptor(document, "visibilityState");
  try {
    Object.defineProperty(document, "visibilityState", {
      configurable: true,
      value: "hidden",
    });
    fireEvent(document, new Event("visibilitychange"));
    await act(async () =>
      release({
        batch_id: "late",
        count: 1,
        errors: [],
        source_type: "csv",
        rows: [{
          product_code: "001",
          display_name: "시험 제품",
          quantity: 10,
          unit: "정",
          as_of: "2026-11-17T00:00:00Z",
        }],
      })
    );
    expect(screen.queryByLabelText("선택한 파일")).toBeNull();
    expect(screen.queryByText("확인한 재고 반영")).toBeNull();
  } finally {
    if (original) Object.defineProperty(document, "visibilityState", original);
    else {delete (document as unknown as Record<string, unknown>)
        .visibilityState;}
  }
});
