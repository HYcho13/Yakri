// @vitest-environment jsdom
import {
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { SiteAccountMenu } from "./SiteAccountMenu";
import type { PatientAccountRepository } from "../../features/patient/patientAccountRepository";
afterEach(cleanup);
it("signed-in administrator has account, pharmacy and logout actions", async () => {
  const logout = vi.fn(async () => {});
  const repo = {
    currentUser: async () => ({ id: "admin", email: "admin@example.invalid" }),
    watchAuth: () => () => {},
    landingRole: async () => "admin",
    signOut: logout,
  } as unknown as PatientAccountRepository;
  render(<SiteAccountMenu repository={repo} />);
  fireEvent.click(await screen.findByText("내 정보 ▾"));
  await screen.findByText("운영자 / 관리자");
  expect(screen.getByRole("link", { name: "관리자 검토" })).toBeTruthy();
  expect(
    screen.getByRole("link", { name: "내 약국 · 가입 신청" }),
  ).toBeTruthy();
  expect(screen.queryByText("담당자 로그인")).toBeNull();
  fireEvent.click(screen.getByRole("button", { name: "로그아웃" }));
  await waitFor(() => expect(logout).toHaveBeenCalledTimes(1));
  expect(await screen.findByText("로그인")).toBeTruthy();
});
it("guest menu has login and no account identity", () => {
  render(<SiteAccountMenu repository={null} />);
  fireEvent.click(screen.getByText("내 정보 ▾"));
  expect(screen.getByRole("link", { name: "로그인" })).toBeTruthy();
  expect(screen.getByText("방문자")).toBeTruthy();
});

it("settings are available to guests and Escape closes the panel", () => {
  const choose = vi.fn();
  render(
    <SiteAccountMenu
      repository={null}
      appearance={{ choice: "light", choose }}
    />,
  );
  expect(screen.queryByRole("group", { name: "화면 테마" })).toBeNull();
  fireEvent.click(screen.getByText("내 정보 ▾"));
  fireEvent.click(screen.getByRole("button", { name: /설정/ }));
  expect(screen.getByRole("heading", { name: "웹 화면 설정" })).toBeTruthy();
  expect(
    screen.getByRole("button", { name: "화이트" }).getAttribute("aria-pressed"),
  ).toBe("true");
  fireEvent.click(screen.getByRole("button", { name: "기기 설정" }));
  expect(choose).toHaveBeenCalledWith("system");
  fireEvent.click(screen.getByRole("button", { name: "← 내 정보로 돌아가기" }));
  expect(screen.getByRole("link", { name: "로그인" })).toBeTruthy();
  fireEvent.keyDown(screen.getByText("내 정보 ▾"), { key: "Escape" });
  expect(screen.getByText("내 정보 ▾").closest("details")?.open).toBe(false);
});
