// @vitest-environment jsdom
import { afterEach, expect, it, vi } from "vitest";
import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
import { ConsentEvidenceReviewPanel } from "./ConsentEvidenceReviewPanel";
import type { EvidenceReviewRepository } from "./consentEvidenceRepository";
afterEach(() => {
  cleanup();
  vi.restoreAllMocks();
  localStorage.clear();
});
function repo() {
  let reset = () => {};
  return {
    list: vi.fn(async () => [
      {
        id: "receipt",
        user_id: "qa-user",
        account_email: "qa@example.test",
        display_name: "테스트 이용자",
        legal_name: null,
        account_type: "user" as const,
        method: "handwritten",
        received_at: "2026-10-12",
        signature_deleted_at: null,
        document_set_hash: "hash",
      },
    ]),
    read: vi.fn<EvidenceReviewRepository["read"]>(async () => ({
      receipt: {
        id: "receipt",
        user_id: "qa-user",
        method: "handwritten",
        received_at: "2026-10-12",
        signature_deleted_at: null,
        document_set_hash: "hash",
        documents: [
          {
            type: "terms",
            title: "테스트 약관",
            version: "v1",
            body: "QA document snapshot",
          },
        ],
      },
      signature_base64: btoa("synthetic-test-bytes"),
    })),
    watchAuth: (cb: () => void) => {
      reset = cb;
      return () => {};
    },
    reset: () => reset(),
  } satisfies EvidenceReviewRepository & { reset(): void };
}
it("requires an access reason; closes and revokes the memory URL on blur", async () => {
  const create = vi
    .spyOn(URL, "createObjectURL")
    .mockReturnValue("blob:qa-signature");
  const revoke = vi.spyOn(URL, "revokeObjectURL").mockImplementation(() => {});
  const r = repo();
  render(<ConsentEvidenceReviewPanel repository={r} />);
  expect((screen.getByText("보관 내역 불러오기") as HTMLButtonElement).disabled).toBe(true);
  fireEvent.change(screen.getByLabelText("열람 사유"), {
    target: { value: "QA 테스트 증빙 확인" },
  });
  fireEvent.click(screen.getByText("보관 내역 불러오기"));
  await screen.findByText("증빙 열람");
  expect(r.list).toHaveBeenCalledWith("QA 테스트 증빙 확인");
  expect(screen.getByText("테스트 이용자")).toBeTruthy();
  expect(screen.getByText("일반 사용자 계정")).toBeTruthy();
  expect(screen.getByText("제출된 실명 없음")).toBeTruthy();
  expect(screen.getByText("qa@example.test")).toBeTruthy();
  expect(screen.queryByText("qa-user")).toBeNull();
  fireEvent.click(screen.getByText("기록 식별자"));
  expect(screen.getByText("계정 ID: qa-user")).toBeTruthy();
  fireEvent.click(screen.getByText("증빙 열람"));
  await screen.findByAltText("보관된 자필 서명 원본");
  expect(r.read).toHaveBeenCalledWith("receipt", "QA 테스트 증빙 확인");
  expect(create).toHaveBeenCalledOnce();
  fireEvent(window, new Event("blur"));
  expect(screen.queryByAltText("보관된 자필 서명 원본")).toBeNull();
  expect(revoke).toHaveBeenCalledWith("blob:qa-signature");
});
it("auth changes discard a late evidence response and clear old metadata", async () => {
  vi.spyOn(URL, "createObjectURL").mockReturnValue("blob:must-not-show");
  const r = repo();
  let finish!: (
    value: Awaited<ReturnType<EvidenceReviewRepository["read"]>>,
  ) => void;
  r.read.mockImplementation(() => new Promise((resolve) => (finish = resolve)));
  render(<ConsentEvidenceReviewPanel repository={r} />);
  fireEvent.change(screen.getByLabelText("열람 사유"), {
    target: { value: "QA 계정 격리 확인" },
  });
  fireEvent.click(screen.getByText("보관 내역 불러오기"));
  await screen.findByText("증빙 열람");
  fireEvent.click(screen.getByText("증빙 열람"));
  act(() => r.reset());
  await act(async () =>
    finish({
      receipt: {
        id: "receipt",
        user_id: "qa-user",
        method: "handwritten",
        received_at: "2026-10-12",
        signature_deleted_at: null,
        document_set_hash: "hash",
      },
      signature_base64: btoa("synthetic"),
    }),
  );
  expect(screen.queryByAltText("보관된 자필 서명 원본")).toBeNull();
  expect(screen.queryByText("증빙 열람")).toBeNull();
  expect(URL.createObjectURL).not.toHaveBeenCalled();
});
