// @vitest-environment jsdom
import { act, cleanup, renderHook } from "@testing-library/react";
import { afterEach, beforeEach, expect, it, vi } from "vitest";
import { initializeWebsiteTheme, useWebsiteTheme } from "./websiteTheme";
let dark = true;
const listeners = new Set<() => void>();
beforeEach(() => {
  localStorage.clear();
  dark = true;
  listeners.clear();
  vi.stubGlobal("matchMedia", () => ({
    get matches() {
      return dark;
    },
    addEventListener: (_event: string, callback: () => void) =>
      listeners.add(callback),
    removeEventListener: (_event: string, callback: () => void) =>
      listeners.delete(callback),
  }));
});
afterEach(() => {
  cleanup();
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
  localStorage.clear();
  document.documentElement.removeAttribute("data-theme");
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
