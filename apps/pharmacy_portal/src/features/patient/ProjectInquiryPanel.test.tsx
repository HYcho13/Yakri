// @vitest-environment jsdom
import {
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { ProjectInquiryPanel } from "./ProjectInquiryPanel";
import type { ProjectPharmacyRepository } from "./projectPharmacyRepository";
import type { DemoInquiry } from "../demo/demoRepository";
import { ProjectClaimsPanel } from "../admin/ProjectClaimsPanel";
afterEach(cleanup);
const medicine = {
  productCode: "official-code",
  displayName: "공식 약품",
  ingredientName: null,
  dosageForm: null,
  strength: null,
  manufacturer: null,
};
const row: DemoInquiry = {
  id: "saved-id",
  pharmacy_name: "자유 이름 약국",
  medicine_items: [{ displayName: "공식 약품" }],
  status: "queued",
  created_at: new Date().toISOString(),
  expires_at: "2099-01-01T00:00:00Z",
  received_at: null,
};
class Fake implements ProjectPharmacyRepository {
  target = "";
  fail = false;
  connected = "";
  async list() {
    return [{ pharmacy_id: "custom-pharmacy", display_name: "자유 이름 약국" }];
  }
  async send(id: string) {
    this.target = id;
    if (this.fail) throw new Error("전송 실패");
    return row;
  }
  async fetch() {
    return {
      ...row,
      status: "responded" as const,
      response_items: [{ displayName: "공식 약품", status: "available" }],
      responded_at: new Date().toISOString(),
      response_expires_at: "2099-01-01T00:00:00Z",
    };
  }
  async cancel() {
    return { ...row, status: "cancelled" as const };
  }
  async claims() {
    return [
      {
        id: "custom-claim",
        pharmacy_name: "자유 이름 약국",
        pharmacy_id: this.connected ? "custom-pharmacy" : null,
      },
    ];
  }
  async connect(id: string) {
    this.connected = id;
  }
}
it("saves the selected pharmacy before receipt and fetches the staff response", async () => {
  const repo = new Fake();
  render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
  fireEvent.click(await screen.findByText("선택한 약국에 문의 보내기"));
  expect(
    await screen.findByText("문의 접수 완료 · 담당자 확인 대기"),
  ).toBeTruthy();
  expect(repo.target).toBe("custom-pharmacy");
  fireEvent.click(screen.getByText("상태 다시 확인"));
  expect(await screen.findByText("담당자가 응답했어요")).toBeTruthy();
  expect(screen.getByText("공식 약품 · 확인됨")).toBeTruthy();
});
it("failed sends do not claim success and can be retried", async () => {
  const repo = new Fake();
  repo.fail = true;
  render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
  fireEvent.click(await screen.findByText("선택한 약국에 문의 보내기"));
  await screen.findByText("전송 실패");
  expect(screen.queryByText("문의 접수 완료 · 담당자 확인 대기")).toBeNull();
  repo.fail = false;
  fireEvent.click(screen.getByText("선택한 약국에 문의 보내기"));
  expect(
    await screen.findByText("문의 접수 완료 · 담당자 확인 대기"),
  ).toBeTruthy();
});
it("operator connects an arbitrary claim and refreshes the actual connection", async () => {
  const repo = new Fake();
  render(<ProjectClaimsPanel repository={repo} />);
  await screen.findByText("검토 완료 · 승인");
  expect(
    (screen.getByText("검토 완료 · 승인") as HTMLButtonElement).disabled,
  ).toBe(true);
  fireEvent.click(screen.getByRole("checkbox"));
  fireEvent.click(screen.getByText("검토 완료 · 승인"));
  await waitFor(() => expect(repo.connected).toBe("custom-claim"));
  expect(await screen.findByText("프로젝트 승인 완료")).toBeTruthy();
});

it("Cancels a queued project inquiry once and removes the cancel action", async () => {
  const repo = new Fake();
  const cancel = vi.spyOn(repo, "cancel");
  render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
  fireEvent.click(await screen.findByText("선택한 약국에 문의 보내기"));
  const button = await screen.findByText("문의 취소");
  fireEvent.click(button);
  fireEvent.click(button);
  await screen.findByText("문의가 취소되었어요");
  expect(cancel).toHaveBeenCalledOnce();
  expect(screen.queryByText("문의 취소")).toBeNull();
});
it("Fetches current state when staff receipt wins the cancellation race", async () => {
  const repo = new Fake();
  repo.cancel = async () => {
    throw new Error("담당자가 먼저 수신했어요.");
  };
  repo.fetch = async () => ({ ...row, status: "received" as const }) as any;
  render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
  fireEvent.click(await screen.findByText("선택한 약국에 문의 보내기"));
  fireEvent.click(await screen.findByText("문의 취소"));
  await screen.findByText("담당자가 문의를 확인했어요");
  await screen.findByText("담당자가 먼저 수신했어요.");
  expect(screen.queryByText("문의 취소")).toBeNull();
});
