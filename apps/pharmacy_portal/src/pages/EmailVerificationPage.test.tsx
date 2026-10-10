// @vitest-environment jsdom
import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
} from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { EmailVerificationPage } from "./EmailVerificationPage";
import type { EmailVerificationState } from "../features/patient/emailVerificationRepository";
afterEach(() => {
  cleanup();
  vi.useRealTimers();
  window.history.replaceState(null, "", "/");
});

it("확인이 끝나기 전 성공을 표시하지 않고 검증 후 일반 회원 다음 행동을 제시한다", async () => {
  let resolve!: (state: EmailVerificationState) => void;
  window.history.replaceState(null, "", "/?auth_callback=1");
  render(
    <EmailVerificationPage
      repository={{
        verifyCurrentEmail: () =>
          new Promise((r) => {
            resolve = r;
          }),
      }}
    />,
  );
  expect(screen.getByText("이메일 인증을 확인하고 있어요")).toBeTruthy();
  expect(screen.queryByText("이메일 인증이 완료됐어요")).toBeNull();
  await act(async () => resolve("confirmed"));
  expect(screen.getByText("이메일 인증이 완료됐어요")).toBeTruthy();
  expect(
    screen.getByRole("link", { name: /약리 시작하기/ }).getAttribute("href"),
  ).toBe("#/web");
});
it("담당자는 인증 완료 후 약국 정보 등록으로 이어진다", async () => {
  render(
    <EmailVerificationPage
      audience="staff"
      repository={{ verifyCurrentEmail: async () => "confirmed" }}
    />,
  );
  await screen.findByText("이메일 인증이 완료됐어요");
  expect(
    screen
      .getByRole("link", { name: /약국 정보 등록하기/ })
      .getAttribute("href"),
  ).toBe("#/pharmacy-workspace");
  expect(
    screen.getByText("이메일 인증과 약국 담당자 승인은 별도 단계입니다."),
  ).toBeTruthy();
});
it("만료 링크는 기존 로그인 세션이 있어도 해당 링크의 성공으로 표시하지 않는다", async () => {
  window.history.replaceState(
    null,
    "",
    "/?auth_callback=1#error=access_denied&error_code=otp_expired",
  );
  const verifyCurrentEmail = vi.fn().mockResolvedValue("confirmed");
  render(<EmailVerificationPage repository={{ verifyCurrentEmail }} />);
  expect(screen.getByText("인증 링크를 다시 받아 주세요")).toBeTruthy();
  expect(verifyCurrentEmail).not.toHaveBeenCalled();
  expect(screen.queryByText("이메일 인증이 완료됐어요")).toBeNull();
});
it("query만 있고 검증된 세션이 없으면 완료를 표시하지 않는다", async () => {
  window.history.replaceState(null, "", "/?auth_callback=1");
  render(
    <EmailVerificationPage
      repository={{ verifyCurrentEmail: async () => "no-session" }}
    />,
  );
  await screen.findByText("이메일 인증을 마쳐 주세요");
  expect(screen.queryByText("이메일 인증이 완료됐어요")).toBeNull();
});
it("일시적인 서버 실패 후 다시 확인으로 복구한다", async () => {
  const verifyCurrentEmail = vi
    .fn()
    .mockRejectedValueOnce(new Error("offline"))
    .mockResolvedValueOnce("confirmed");
  render(<EmailVerificationPage repository={{ verifyCurrentEmail }} />);
  await screen.findByText("인증 상태를 확인하지 못했어요");
  fireEvent.click(screen.getByRole("button", { name: "인증 상태 다시 확인" }));
  await screen.findByText("이메일 인증이 완료됐어요");
  expect(verifyCurrentEmail).toHaveBeenCalledTimes(2);
});
it("응답 지연에는 무한 대기 대신 재시도 동작을 제공한다", async () => {
  vi.useFakeTimers();
  render(
    <EmailVerificationPage
      repository={{ verifyCurrentEmail: () => new Promise(() => {}) }}
    />,
  );
  await act(async () => {
    vi.advanceTimersByTime(15000);
  });
  expect(
    screen.getByRole("button", { name: "인증 상태 다시 확인" }),
  ).toBeTruthy();
  expect(screen.queryByText("이메일 인증이 완료됐어요")).toBeNull();
});
