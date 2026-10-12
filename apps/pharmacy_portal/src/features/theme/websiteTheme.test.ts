// @vitest-environment jsdom
import { act, cleanup, renderHook } from "@testing-library/react";
import { afterEach, beforeEach, expect, it, vi } from "vitest";
import { initializeWebsiteTheme, useWebsiteTheme } from "./websiteTheme";
let dark = true;
let reduced = false;
const listeners = new Set<() => void>();
beforeEach(() => {
  localStorage.clear();
  dark = true;
  reduced = false;
  listeners.clear();
  vi.stubGlobal("matchMedia", (query: string) => ({
    get matches() {
      return query.includes("reduced-motion") ? reduced : dark;
    },
    addEventListener: (_event: string, callback: () => void) =>
      listeners.add(callback),
    removeEventListener: (_event: string, callback: () => void) =>
      listeners.delete(callback),
  }));
});
afterEach(() => {
  cleanup();
  vi.useRealTimers();
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
  localStorage.clear();
  document.documentElement.removeAttribute("data-theme");
  document.documentElement.classList.remove("theme-changing");
  document.documentElement.style.colorScheme = "";
});
it("starts in white mode even when the OS is dark", () => {
  initializeWebsiteTheme();
  expect(document.documentElement.dataset.theme).toBe("light");
  const { result } = renderHook(useWebsiteTheme);
  expect(result.current.choice).toBe("light");
  expect(result.current.theme).toBe("light");
});
it("switches, persists and restores an explicit choice", () => {
  const first = renderHook(useWebsiteTheme);
  act(() => first.result.current.choose("dark"));
  expect(document.documentElement.dataset.theme).toBe("dark");
  expect(localStorage.getItem("yakri.website.theme")).toBe("dark");
  first.unmount();
  const second = renderHook(useWebsiteTheme);
  expect(second.result.current.theme).toBe("dark");
  act(() => second.result.current.choose("light"));
  expect(document.documentElement.dataset.theme).toBe("light");
});
it("follows OS changes only when system is selected", () => {
  const { result, unmount } = renderHook(useWebsiteTheme);
  act(() => result.current.choose("system"));
  expect(result.current.theme).toBe("dark");
  act(() => {
    dark = false;
    listeners.forEach((fn) => fn());
  });
  expect(result.current.theme).toBe("light");
  act(() => result.current.choose("light"));
  act(() => {
    dark = true;
    listeners.forEach((fn) => fn());
  });
  expect(result.current.theme).toBe("light");
  unmount();
  expect(listeners.size).toBe(0);
});
it("syncs another tab and returns to white when saved preference is removed", () => {
  const { result } = renderHook(useWebsiteTheme);
  act(() => {
    localStorage.setItem("yakri.website.theme", "dark");
    window.dispatchEvent(
      new StorageEvent("storage", { key: "yakri.website.theme" }),
    );
  });
  expect(result.current.theme).toBe("dark");
  act(() => {
    localStorage.clear();
    window.dispatchEvent(new StorageEvent("storage", { key: null }));
  });
  expect(result.current.theme).toBe("light");
});
it("works in memory when browser storage is blocked", () => {
  vi.spyOn(Storage.prototype, "getItem").mockImplementation(() => {
    throw new Error("blocked");
  });
  vi.spyOn(Storage.prototype, "setItem").mockImplementation(() => {
    throw new Error("blocked");
  });
  const { result } = renderHook(useWebsiteTheme);
  expect(result.current.theme).toBe("light");
  act(() => result.current.choose("dark"));
  expect(result.current.theme).toBe("dark");
});

it("Skips first-paint animation but smoothly retargets rapid theme changes and cleans up", () => {
  vi.useFakeTimers();
  initializeWebsiteTheme();
  expect(document.documentElement.classList.contains("theme-changing")).toBe(
    false,
  );
  const { result } = renderHook(useWebsiteTheme);
  act(() => result.current.choose("dark"));
  expect(document.documentElement.classList.contains("theme-changing")).toBe(
    true,
  );
  act(() => {
    vi.advanceTimersByTime(200);
    result.current.choose("light");
  });
  expect(document.documentElement.dataset.theme).toBe("light");
  act(() => vi.advanceTimersByTime(560));
  expect(document.documentElement.classList.contains("theme-changing")).toBe(
    false,
  );
});
it("Reduced-motion theme selection updates immediately without transition markers", () => {
  reduced = true;
  initializeWebsiteTheme();
  const { result } = renderHook(useWebsiteTheme);
  act(() => result.current.choose("dark"));
  expect(document.documentElement.dataset.theme).toBe("dark");
  expect(document.documentElement.classList.contains("theme-changing")).toBe(
    false,
  );
});
