// @vitest-environment jsdom
import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, expect, it } from "vitest";
import { isLivePresentation, LivePatientShell } from "./LivePatientShell";

afterEach(() => {
  cleanup();
  window.location.hash = "";
});
it("adds app navigation only to the explicitly embedded patient screen", () => {
  expect(isLivePresentation("?presentation=live")).toBe(true);
  expect(isLivePresentation("?presentation=other")).toBe(false);
  render(
    <LivePatientShell enabled={false}>
      <p>original</p>
    </LivePatientShell>,
  );
  expect(screen.getByText("original")).toBeTruthy();
  expect(screen.queryByRole("navigation")).toBeNull();
});
it("accepts the parent theme while rejecting other senders and malformed messages", () => {
  const { container } = render(
    <LivePatientShell enabled>
      <p>content</p>
    </LivePatientShell>,
  );
  const app = container.firstElementChild!;
  const message = (origin: string, source: Window | null, dark: unknown) =>
    fireEvent(
      window,
      new MessageEvent("message", {
        origin,
        source,
        data: { yakriPresentationTheme: true, dark },
      }),
    );
  message("https://untrusted.invalid", window.parent, true);
  message(window.location.origin, null, true);
  message(window.location.origin, window.parent, "dark");
  expect(app.getAttribute("data-theme")).toBe("light");
  message(window.location.origin, window.parent, true);
  expect(app.getAttribute("data-theme")).toBe("dark");
  expect(screen.getByText("content")).toBeTruthy();
});
it("opens and focuses the existing account settings without navigating away", () => {
  render(
    <LivePatientShell enabled>
      <details className="liveAccountDetails">
        <summary>계정</summary>
        <input aria-label="이메일" />
      </details>
    </LivePatientShell>,
  );
  const hash = window.location.hash;
  fireEvent.click(screen.getByRole("button", { name: "내 계정" }));
  expect(screen.getByText("계정").closest("details")?.open).toBe(true);
  expect(document.activeElement).toBe(screen.getByText("계정"));
  expect(window.location.hash).toBe(hash);
});
it("returns from the inquiry screen to account settings in the patient route", () => {
  render(
    <LivePatientShell enabled>
      <p>inbox</p>
    </LivePatientShell>,
  );
  fireEvent.click(screen.getByRole("button", { name: "내 계정" }));
  expect(window.location.hash).toBe("#/web?view=patient&account=1");
});
