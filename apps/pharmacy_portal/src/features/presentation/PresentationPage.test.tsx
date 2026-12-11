// @vitest-environment jsdom
import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
  within,
} from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { PresentationPage } from "./PresentationPage";
import { DemoShowcasePage } from "../../pages/DemoShowcasePage";
afterEach(() => {
  cleanup();
  vi.restoreAllMocks();
  vi.unstubAllEnvs();
});
it("uses the redesigned page as the default demo in every environment", () => {
  vi.stubEnv("VITE_YAKRI_FULL_SHOWCASE", "true");
  render(<DemoShowcasePage />);
  expect(
    screen.getByRole("heading", { level: 1, name: /문의부터 응답까지/ }),
  ).toBeTruthy();
  expect(
    screen.getByRole("link", { name: "약리 서비스로 돌아가기" }),
  ).toBeTruthy();
});
it("moves keyboard focus into the workspace without changing the hash route", () => {
  render(<PresentationPage />);
  const hash = window.location.hash;
  fireEvent.click(screen.getByRole("link", { name: "시연 화면으로 바로가기" }));
  expect(document.activeElement).toBe(
    screen.getByRole("region", { name: "시연 화면" }),
  );
  expect(window.location.hash).toBe(hash);
});
it("retains both connected frames while changing screens and environments", () => {
  vi.stubEnv("VITE_YAKRI_FLUTTER_PREVIEWS", "true");
  render(<PresentationPage />);
  const patient = screen.getByTitle("목업 기준 환자 앱"),
    terminal = screen.getByTitle("목업 기준 약국 단말기");
  expect(patient.getAttribute("src")).toBe("/app/index.html?session=rehearsal");
  fireEvent.click(
    within(screen.getByRole("group", { name: "표시할 화면" })).getByRole(
      "button",
      { name: "약국 단말기" },
    ),
  );
  expect(patient.closest("article")?.hidden).toBe(true);
  expect(screen.getByTitle("목업 기준 약국 단말기")).toBe(terminal);
  fireEvent.click(screen.getByRole("button", { name: "이용 흐름" }));
  expect(screen.getByTitle("약국 단말기 워크플로우").getAttribute("src")).toBe(
    "/workflow/index.html",
  );
  fireEvent.click(screen.getByRole("button", { name: "서버 연결" }));
  expect(screen.getByTitle("서버 환자 앱").getAttribute("src")).toBe(
    "/?presentation=live#/web?view=patient",
  );
  expect(screen.getByTitle("목업 기준 환자 앱")).toBe(patient);
});
it("requires confirmation before resetting the local rehearsal", () => {
  const confirm = vi.spyOn(window, "confirm").mockReturnValue(false);
  render(<PresentationPage />);
  const frame = screen.getByTitle("목업 기준 환자 앱") as HTMLIFrameElement;
  const send = vi.spyOn(frame.contentWindow!, "postMessage");
  fireEvent.click(screen.getByRole("button", { name: "시연 초기화" }));
  expect(confirm).toHaveBeenCalledOnce();
  expect(send).not.toHaveBeenCalled();
  confirm.mockReturnValue(true);
  fireEvent.click(screen.getByRole("button", { name: "시연 초기화" }));
  expect(send).toHaveBeenCalledWith(
    { yakriPresentation: true, action: "reset" },
    window.location.origin,
  );
});

it("isolates the patient SDK session from the server-only terminal session", () => {
  vi.stubEnv("VITE_YAKRI_FLUTTER_PREVIEWS", "false");
  render(<PresentationPage />);
  fireEvent.click(screen.getByRole("button", { name: "서버 연결" }));
  expect(screen.getByTitle("서버 환자 앱").getAttribute("src")).toBe(
    "/?presentation=live#/web?view=patient",
  );
  expect(screen.getByTitle("서버 약국 업무").getAttribute("src")).toBe(
    "/terminal/index.html?mode=server",
  );
});

it("sends theme changes and initial iframe load without reloading server sessions", () => {
  render(<PresentationPage />);
  fireEvent.click(screen.getByRole("button", { name: "서버 연결" }));
  const patient = screen.getByTitle("서버 환자 앱") as HTMLIFrameElement;
  const terminal = screen.getByTitle("서버 약국 업무") as HTMLIFrameElement;
  const sendPatient = vi.spyOn(patient.contentWindow!, "postMessage");
  const sendTerminal = vi.spyOn(terminal.contentWindow!, "postMessage");
  fireEvent.load(patient);
  expect(sendPatient).toHaveBeenLastCalledWith(
    { yakriPresentationTheme: true, dark: false },
    window.location.origin,
  );
  fireEvent.click(screen.getByRole("button", { name: "다크 모드로 보기" }));
  for (const send of [sendPatient, sendTerminal])
    expect(send).toHaveBeenLastCalledWith(
      { yakriPresentationTheme: true, dark: true },
      window.location.origin,
    );
  expect(screen.getByTitle("서버 환자 앱")).toBe(patient);
  expect(screen.getByTitle("서버 약국 업무")).toBe(terminal);
});

it("keeps server sessions mounted when navigating between environments", () => {
  render(<PresentationPage />);
  fireEvent.click(screen.getByRole("button", { name: "서버 연결" }));
  const patient = screen.getByTitle("서버 환자 앱");
  const terminal = screen.getByTitle("서버 약국 업무");
  fireEvent.click(screen.getByRole("button", { name: "서비스 체험" }));
  expect(patient.closest("section")?.hidden).toBe(true);
  fireEvent.click(screen.getByRole("button", { name: "이용 흐름" }));
  fireEvent.click(screen.getByRole("button", { name: "서버 연결" }));
  expect(screen.getByTitle("서버 환자 앱")).toBe(patient);
  expect(screen.getByTitle("서버 약국 업무")).toBe(terminal);
});
it("resends the current theme when the patient app mounts after iframe load", () => {
  render(<PresentationPage />);
  fireEvent.click(screen.getByRole("button", { name: "다크 모드로 보기" }));
  fireEvent.click(screen.getByRole("button", { name: "서버 연결" }));
  const patient = screen.getByTitle("서버 환자 앱") as HTMLIFrameElement;
  const send = vi.spyOn(patient.contentWindow!, "postMessage");
  const ready = (origin: string, source: Window | null) =>
    fireEvent(
      window,
      new MessageEvent("message", {
        origin,
        source,
        data: { yakriPresentationReady: true },
      }),
    );
  ready("https://other.invalid", patient.contentWindow);
  ready(window.location.origin, window);
  expect(send).not.toHaveBeenCalled();
  ready(window.location.origin, patient.contentWindow);
  expect(send).toHaveBeenLastCalledWith(
    { yakriPresentationTheme: true, dark: true },
    window.location.origin,
  );
});
it("changes the presentation theme without replacing either device", () => {
  render(<PresentationPage />);
  const patient = screen.getByTitle("목업 기준 환자 앱");
  fireEvent.click(screen.getByRole("button", { name: "다크 모드로 보기" }));
  expect(screen.getByRole("main").getAttribute("data-theme")).toBe("dark");
  expect(screen.getByTitle("목업 기준 환자 앱")).toBe(patient);
  fireEvent.click(screen.getByRole("button", { name: "라이트 모드로 보기" }));
  expect(screen.getByRole("main").getAttribute("data-theme")).toBe("light");
});
it("supports page fullscreen and Escape when browser fullscreen is denied", async () => {
  render(<PresentationPage />);
  const main = screen.getByRole("main");
  main.requestFullscreen = vi.fn().mockRejectedValue(new Error("unavailable"));
  await act(async () => {
    fireEvent.click(screen.getByRole("button", { name: "발표용 전체화면" }));
  });
  expect(main.getAttribute("data-fullscreen")).toBe("true");
  fireEvent.keyDown(document, { key: "Escape" });
  expect(main.getAttribute("data-fullscreen")).toBe("false");
});
it("announces offline server access and clears the notice on reconnect", () => {
  vi.spyOn(navigator, "onLine", "get").mockReturnValue(false);
  render(<PresentationPage />);
  expect(screen.getByRole("status").textContent).toContain(
    "인터넷 연결이 끊겼어요",
  );
  vi.spyOn(navigator, "onLine", "get").mockReturnValue(true);
  fireEvent(window, new Event("online"));
  expect(screen.queryByRole("status")).toBeNull();
});
