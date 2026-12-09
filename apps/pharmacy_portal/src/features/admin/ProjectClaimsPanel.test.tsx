// @vitest-environment jsdom
import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
  within,
} from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { ProjectClaimsPanel } from "./ProjectClaimsPanel";
import type { ProjectPharmacyRepository } from "../patient/projectPharmacyRepository";
afterEach(cleanup);
it("changing application clears the previous review confirmation", async () => {
  const repo = {
    claims: async () => [
      {
        id: "one",
        pharmacy_name: "첫 약국",
        pharmacy_id: null,
        address: "첫 주소",
      },
      {
        id: "two",
        pharmacy_name: "두번째 약국",
        pharmacy_id: null,
        address: "둘 주소",
      },
    ],
    connect: vi.fn(async () => {}),
    list: async () => [],
    send: vi.fn(),
    fetch: vi.fn(),
    cancel: vi.fn(),
  } satisfies ProjectPharmacyRepository;
  await act(async () => {
    render(<ProjectClaimsPanel repository={repo} />);
  });
  expect(screen.getByText("첫 주소", { selector: "dd" })).toBeTruthy();
  fireEvent.click(screen.getByRole("checkbox"));
  const approve = screen.getByRole<HTMLButtonElement>("button", {
    name: "검토 완료 · 승인",
  });
  await waitFor(() => expect(approve.disabled).toBe(false));
  fireEvent.click(
    within(
      screen.getByRole("region", { name: "계정 연결 신청 목록" }),
    ).getByRole("button", { name: /두번째 약국/ }),
  );
  expect(screen.getByText("둘 주소", { selector: "dd" })).toBeTruthy();
  expect((screen.getByRole("checkbox") as HTMLInputElement).checked).toBe(
    false,
  );
  expect(
    (
      screen.getByRole("button", {
        name: "검토 완료 · 승인",
      }) as HTMLButtonElement
    ).disabled,
  ).toBe(true);
  expect(repo.connect).not.toHaveBeenCalled();
});

it("legacy incomplete applications remain blocked until evidence is supplemented", async () => {
  const repo = {
    claims: async () => [
      {
        id: "legacy",
        pharmacy_name: "기존 신청",
        pharmacy_id: null,
        proof_complete: false,
      },
    ],
    connect: vi.fn(async () => {}),
    list: async () => [],
    send: vi.fn(),
    fetch: vi.fn(),
    cancel: vi.fn(),
  } satisfies ProjectPharmacyRepository;
  render(<ProjectClaimsPanel repository={repo} />);
  await screen.findByText("자료 보완 필요");
  expect((screen.getByRole("checkbox") as HTMLInputElement).disabled).toBe(
    true,
  );
  expect(
    (
      screen.getByRole("button", {
        name: "검토 완료 · 승인",
      }) as HTMLButtonElement
    ).disabled,
  ).toBe(true);
  expect(repo.connect).not.toHaveBeenCalled();
});

it("refreshes an approved claim without calling the approval-only RPC", async () => {
  const repo = {
    claims: vi.fn(async () => [{
      id: "approved",
      pharmacy_name: "QA 약국",
      pharmacy_id: "pharmacy",
      proof_complete: true,
      claim_status: "approved",
    }]),
    connect: vi.fn(async () => {}),
    list: async () => [],
    send: vi.fn(),
    fetch: vi.fn(),
    cancel: vi.fn(),
  } satisfies ProjectPharmacyRepository;
  render(<ProjectClaimsPanel repository={repo} />);
  fireEvent.click(await screen.findByRole("button", { name: "승인 상태 새로고침" }));
  await screen.findByText(/프로젝트 약국 연결이 유지되고 있습니다/);
  expect(repo.connect).not.toHaveBeenCalled();
  expect(repo.claims).toHaveBeenCalledTimes(2);
});
