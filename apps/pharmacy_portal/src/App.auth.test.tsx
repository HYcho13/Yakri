// @vitest-environment jsdom
import { cleanup, render, screen, waitFor } from "@testing-library/react";
import { afterEach, beforeEach, expect, it, vi } from "vitest";
import { App } from "./App";
vi.mock("./pages/PatientWebPage", () => ({
  PatientWebPage: () => <main>인증 계정 화면</main>,
}));
vi.mock("./pages/StaffWorkspacePage", () => ({
  StaffWorkspacePage: () => <main>담당자 가입 및 등록 화면</main>,
}));
vi.mock("./pages/EmailVerificationPage", () => ({
  EmailVerificationPage: () => <main>이메일 인증 전용 화면</main>,
}));
vi.mock("./pages/IntroPage", () => ({
  IntroPage: () => <main>소개 화면</main>,
}));
beforeEach(() => {
  vi.spyOn(window, "scrollTo").mockImplementation(() => {});
});
afterEach(() => {
  cleanup();
  vi.restoreAllMocks();
  window.history.replaceState(null, "", "/");
});
it("만료 인증 fragment로 들어오면 소개 대신 계정 화면을 연다", async () => {
  window.history.replaceState(
    null,
    "",
    "/#error=access_denied&error_code=otp_expired",
  );
  render(<App />);
  expect(await screen.findByText("이메일 인증 전용 화면")).toBeTruthy();
  expect(screen.queryByText("소개 화면")).toBeNull();
});
it("인증 성공 후 hash가 없어져도 콜백 query가 계정 화면을 유지한다", async () => {
  window.history.replaceState(null, "", "/?auth_callback=1");
  render(<App />);
  expect(await screen.findByText("이메일 인증 전용 화면")).toBeTruthy();
});
it("인증 후에도 사용자가 소개 링크를 선택하면 소개 화면으로 이동한다", () => {
  window.history.replaceState(null, "", "/?auth_callback=1#/");
  render(<App />);
  expect(screen.getByText("소개 화면")).toBeTruthy();
});

it("담당자 인증 콜백도 인증 전용 화면에서 확인한다", async () => {
  window.history.replaceState(null, "", "/?auth_callback=staff");
  render(<App />);
  expect(await screen.findByText("이메일 인증 전용 화면")).toBeTruthy();
});
it("약국 회원가입 링크로 담당자 가입 화면에 진입한다", async () => {
  window.history.replaceState(null, "", "/#/pharmacy-signup");
  render(<App />);
  expect(await screen.findByText("담당자 가입 및 등록 화면")).toBeTruthy();
});

it("theme selection updates the header logo and the page theme together", async () => {
  const { fireEvent } = await import("@testing-library/react");
  localStorage.removeItem("yakri.website.theme");
  window.history.replaceState(null, "", "/#/");
  render(<App />);
  expect(screen.queryByRole("combobox", { name: "화면 테마" })).toBeNull();
  fireEvent.click(screen.getByText("내 정보 ▾"));
  fireEvent.click(screen.getByRole("button", { name: /설정/ }));
  fireEvent.click(screen.getByRole("button", { name: "다크" }));
  expect(screen.getByAltText(/캡슐 도로 로고/).getAttribute("src")).toBe(
    "/yakri-brandmark-dark.png",
  );
  expect(document.documentElement.dataset.theme).toBe("dark");
  fireEvent.click(screen.getByRole("button", { name: "화이트" }));
  expect(screen.getByAltText(/캡슐 도로 로고/).getAttribute("src")).toBe(
    "/yakri-brandmark-light.png",
  );
  localStorage.removeItem("yakri.website.theme");
});

it("display language keeps a symbol-only header while translating its accessible name and title", async () => {
  const { fireEvent } = await import("@testing-library/react");
  localStorage.removeItem("yakri.website.language");
  window.history.replaceState(null, "", "/#/");
  const first = render(<App />);
  expect(document.querySelector(".brand")?.textContent).toBe("");
  fireEvent.click(screen.getByText("내 정보 ▾"));
  fireEvent.click(screen.getByRole("button", { name: "설정" }));
  fireEvent.click(screen.getByRole("button", { name: "English" }));
  expect(document.querySelector(".brand")?.textContent).toBe("");
  expect(screen.getByAltText("YakRi capsule road logo")).toBeTruthy();
  expect(document.title).toBe("YakRi | Connecting you to your medicine");
  expect(document.documentElement.lang).toBe("en");
  expect(screen.getByRole("link", { name: "About" })).toBeTruthy();
  first.unmount();
  render(<App />);
  expect(document.querySelector(".brand")?.textContent).toBe("");
  fireEvent.click(screen.getByText("My account ▾"));
  fireEvent.click(screen.getByRole("button", { name: "Settings" }));
  fireEvent.click(screen.getByRole("button", { name: "한국어" }));
  expect(document.querySelector(".brand")?.textContent).toBe("");
  expect(screen.getByAltText("약리 캡슐 도로 로고")).toBeTruthy();
  expect(document.title).toContain("약리");
  localStorage.removeItem("yakri.website.language");
});

it("Reduced-motion route changes have no artificial exit delay", async () => {
  const { act } = await import("@testing-library/react");
  vi.stubGlobal("scrollTo", vi.fn());
  vi.stubGlobal("matchMedia", () => ({
    matches: true,
    addEventListener: () => {},
    removeEventListener: () => {},
  }));
  window.history.replaceState(null, "", "/#/web");
  render(<App />);
  await act(async () => {
    window.location.hash = "#/nearby";
    window.dispatchEvent(new HashChangeEvent("hashchange"));
  });
  expect(document.title).toContain("주변 약국");
  expect(
    document.querySelector(".routeStage")?.classList.contains("route-idle"),
  ).toBe(true);
  vi.unstubAllGlobals();
});
it("Returning to the current route during exit cancels the stale transition", async () => {
  const { act } = await import("@testing-library/react");
  vi.stubGlobal("scrollTo", vi.fn());
  vi.useFakeTimers();
  vi.stubGlobal("matchMedia", () => ({
    matches: false,
    addEventListener: () => {},
    removeEventListener: () => {},
  }));
  window.history.replaceState(null, "", "/#/web");
  render(<App />);
  await act(async () => {
    window.location.hash = "#/nearby";
    window.dispatchEvent(new HashChangeEvent("hashchange"));
  });
  await act(async () => {
    vi.advanceTimersByTime(80);
    window.location.hash = "#/web";
    window.dispatchEvent(new HashChangeEvent("hashchange"));
  });
  await act(async () => vi.advanceTimersByTime(1000));
  expect(document.title).toContain("웹");
  expect(
    document.querySelector(".routeStage")?.classList.contains("route-idle"),
  ).toBe(true);
  vi.useRealTimers();
  vi.unstubAllGlobals();
});

it("opens the integrated public service guide and restores focus on Escape", async () => {
  const { fireEvent } = await import("@testing-library/react");
  localStorage.setItem("yakri.website.language", "ko");
  window.history.replaceState(null, "", "/#/");
  render(<App />);
  const trigger = screen.getByRole("button", { name: "서비스 이용 도움말" });
  trigger.focus();
  fireEvent.click(trigger);
  await screen.findByRole("dialog", { name: "서비스 이용 도움말" });
  fireEvent.click(
    screen.getByRole("button", { name: "위치 권한을 거절했어요" }),
  );
  expect(screen.getByRole("link", { name: /주변 약국 화면 열기/ }))
    .toBeTruthy();
  fireEvent.keyDown(document, { key: "Escape" });
  await waitFor(() =>
    expect(screen.queryByRole("dialog", { name: "서비스 이용 도움말" }))
      .toBeNull()
  );
  expect(document.activeElement).toBe(trigger);
});
it("owns browser scroll restoration only while the staff route is mounted", () => {
  window.history.scrollRestoration = "auto";
  window.history.replaceState(null, "", "/#/pharmacy-workspace");
  document.documentElement.style.scrollBehavior = "smooth";
  vi.mocked(window.scrollTo).mockImplementation(() => {
    expect(document.documentElement.style.scrollBehavior).toBe("auto");
  });
  const { unmount } = render(<App />);
  expect(document.documentElement.style.scrollBehavior).toBe("smooth");
  expect(window.history.scrollRestoration).toBe("manual");
  expect(window.scrollTo).toHaveBeenCalledWith({
    top: 0,
    left: 0,
    behavior: "auto",
  });
  unmount();
  expect(window.history.scrollRestoration).toBe("auto");
  document.documentElement.style.scrollBehavior = "";
});

it("상단 웹 검색 선택은 담당자도 명시적 사용자 검색 화면으로 연결한다", () => {
  localStorage.setItem("yakri.website.language", "ko");
  render(<App />);
  expect(screen.getByRole("link", { name: "웹으로 찾기" }).getAttribute("href"))
    .toBe("#/web?view=patient");
});
