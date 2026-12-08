// @vitest-environment jsdom
import { afterEach, expect, it, vi } from "vitest";
import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { StaffOperationsAssistant } from "./StaffOperationsAssistant";
import type { InventoryRepository } from "../inventory/inventoryRepository";

afterEach(cleanup);

const props = {
  pharmacyId: "assigned",
  pharmacyName: "테스트 약국",
  pending: 2,
  inquiryCount: 7,
  onOpenWaiting: vi.fn(),
};

it("summarizes scoped inquiries and retrieves inventory only on explicit action", async () => {
  const list = vi.fn(async () => ({
    rows: [{product_code:"A", display_name:"시험 품목", quantity:0, unit:"정",
      as_of:"2026-12-01T00:00:00Z", is_stale:true}],
    total: 71,
  }));
  const repository = {
    list, pharmacies: vi.fn(), prepare: vi.fn(), mysql: vi.fn(), commit: vi.fn(),
  } satisfies InventoryRepository;
  render(<StaffOperationsAssistant {...props} repository={repository}/>);
  fireEvent.click(screen.getByRole("button", {name:"약국 업무 도우미"}));
  fireEvent.click(screen.getByRole("button", {name:"문의 현황 요약"}));
  expect(screen.getByText(/7건 중 응답 대기 2건/)).toBeTruthy();
  expect(list).not.toHaveBeenCalled();
  fireEvent.change(screen.getByLabelText("약품명 또는 품목 코드"), {target:{value:"A"}});
  fireEvent.click(screen.getByRole("button", {name:"재고 기록 조회"}));
  expect(list).toHaveBeenCalledWith("assigned", "A", 0);
  expect(await screen.findByText("시험 품목")).toBeTruthy();
  expect(screen.getByText(/71개 기록 중 1개/)).toBeTruthy();
  expect(repository.commit).not.toHaveBeenCalled();
});

it("keeps inventory unavailable without inventory access", () => {
  render(<StaffOperationsAssistant {...props} repository={null}/>);
  fireEvent.click(screen.getByRole("button", {name:"약국 업무 도우미"}));
  expect(screen.getByText("이 약국의 재고 조회 권한을 확인할 수 없어요.")).toBeTruthy();
  expect((screen.getByRole("button", {name:"전체 재고 점검"}) as HTMLButtonElement).disabled).toBe(true);
});
