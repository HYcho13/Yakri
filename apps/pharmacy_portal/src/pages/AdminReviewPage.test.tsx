// @vitest-environment jsdom
import {
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { AdminReviewPage } from "./AdminReviewPage";
import type {
  AdminReviewRepository,
  ReviewApplication,
} from "../features/admin/adminReviewRepository";
afterEach(cleanup);
const row: ReviewApplication = {
  id: "request",
  pharmacy_name: "검토 약국",
  address: "테스트 주소",
  status: "pending",
  credential_last4: "1234",
  business_last4: "7890",
  business_verified_at: "2026-10-08",
  created_at: "2026-10-08",
  reviewed_at: null,
  review_version: 0,
  review_note: null,
  evidence_complete: true,
};
function fake(allowed = true): AdminReviewRepository {
  return {
    email: async () => "admin@example.test",
    watchAuth: () => () => {},
    signIn: async () => {},
    signOut: async () => {},
    allowed: async () => allowed,
    list: vi.fn(async () => [row]),
    proof: vi.fn(async () => ({
      applicant_name: "검토 약사",
      license_number: "00001234",
      licenseUrl: null,
      affiliationUrl: null,
    })),
    review: vi.fn(async () => {}),
  };
}
it("일반 계정은 검토 목록을 요청하지 않는다", async () => {
  const repo = fake(false);
  render(<AdminReviewPage repository={repo} />);
  await screen.findByText("관리자 권한이 없습니다");
  expect(repo.list).not.toHaveBeenCalled();
  expect(screen.queryByText("검토 약국")).toBeNull();
});
it("세 확인 항목과 사유가 있어야 승인하며 명시적으로 열람한 번호만 보여준다", async () => {
  const repo = fake();
  render(<AdminReviewPage repository={repo} />);
  await screen.findByRole("button", { name: /검토 약국/ });
  fireEvent.click(screen.getByRole("button", { name: /검토 약국/ }));
  const button = screen.getByRole("button", {
    name: "확인 완료 · 승인",
  }) as HTMLButtonElement;
  expect(button.disabled).toBe(true);
  expect(screen.queryByText(/00001234/)).toBeNull();
  fireEvent.click(
    screen.getByRole("button", { name: "면허 번호 · 증빙 확인" }),
  );
  await screen.findByText("제출 면허 번호: 00001234");
  for (const box of screen.getAllByRole("checkbox")) fireEvent.click(box);
  fireEvent.change(
    screen.getByRole("textbox", { name: "검토 결과 · 보완 안내" }),
    {
      target: { value: "공식 자료 진위와 본인 소속 확인" },
    },
  );
  expect(button.disabled).toBe(false);
  fireEvent.click(button);
  await waitFor(() =>
    expect(repo.review).toHaveBeenCalledWith(row, {
      decision: "approve",
      note: "공식 자료 진위와 본인 소속 확인",
      license: true,
      identity: true,
      affiliation: true,
    }),
  );
  await screen.findByText(
    "승인했습니다. 해당 약국의 문의 응답 권한을 연결했습니다.",
  );
  expect(screen.queryByText(/00001234/)).toBeNull();
});
it("증빙이 누락된 이전 신청은 확인 항목을 체크해도 승인할 수 없다", async () => {
  const repo = fake();
  repo.list = async () => [{ ...row, evidence_complete: false }];
  render(<AdminReviewPage repository={repo} />);
  fireEvent.click(await screen.findByRole("button", { name: /검토 약국/ }));
  for (const box of screen.getAllByRole("checkbox")) fireEvent.click(box);
  fireEvent.change(
    screen.getByRole("textbox", { name: "검토 결과 · 보완 안내" }),
    {
      target: { value: "검토 메모 테스트" },
    },
  );
  expect(
    (
      screen.getByRole("button", {
        name: "확인 완료 · 승인",
      }) as HTMLButtonElement
    ).disabled,
  ).toBe(true);
});

it("일반 화면 전환은 관리자 설정에서만 명시적으로 실행한다", async () => {
  const repo = fake();
  repo.switchToPatient = vi.fn(async () => {});
  render(<AdminReviewPage repository={repo} />);
  await screen.findByText("설정");
  fireEvent.click(screen.getByText("설정"));
  fireEvent.click(
    screen.getByRole("button", { name: "일반 사용자로 전환하기" }),
  );
  await waitFor(() => expect(repo.switchToPatient).toHaveBeenCalledOnce());
  expect(location.hash).toBe("#/web");
});
