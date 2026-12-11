// @vitest-environment jsdom
import {
  cleanup,
  fireEvent,
  render,
  screen,
  within,
} from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { PresentationPage } from "./PresentationPage";
afterEach(() => {
  cleanup();
  vi.restoreAllMocks();
  vi.unstubAllEnvs();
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
  fireEvent.click(screen.getByRole("button", { name: "워크플로우" }));
  expect(screen.getByTitle("약국 단말기 워크플로우").getAttribute("src")).toBe(
    "/workflow/index.html",
  );
  fireEvent.click(screen.getByRole("button", { name: "기존 서버 앱" }));
  expect(screen.getByTitle("서버 환자 앱").getAttribute("src")).toBe(
    "/live-app/",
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

it("uses the existing server web screens when Flutter previews are not built", () => {
  vi.stubEnv("VITE_YAKRI_FLUTTER_PREVIEWS", "false");
  render(<PresentationPage />);
  fireEvent.click(screen.getByRole("button", { name: "기존 서버 앱" }));
  expect(screen.getByTitle("서버 환자 앱").getAttribute("src")).toBe(
    "/#/web?view=patient",
  );
  expect(screen.getByTitle("서버 약국 업무").getAttribute("src")).toBe(
    "/#/pharmacy-workspace",
  );
});
