// @vitest-environment jsdom
import { act, cleanup, renderHook } from "@testing-library/react";
import { afterEach, beforeEach, expect, it, vi } from "vitest";
import {
  initializeWebsiteLanguage,
  useWebsiteLanguage,
} from "./websiteLanguage";
beforeEach(() => localStorage.clear());
afterEach(() => {
  cleanup();
  vi.restoreAllMocks();
  localStorage.clear();
  document.documentElement.removeAttribute("data-language");
});
it("defaults to the Korean brand", () => {
  initializeWebsiteLanguage();
  const { result } = renderHook(useWebsiteLanguage);
  expect(result.current.language).toBe("ko");
  expect(result.current.brandName).toBe("약리");
  expect(document.documentElement.dataset.language).toBe("ko");
});
it("restores saved English and persists a later Korean choice", () => {
  localStorage.setItem("yakri.website.language", "en");
  initializeWebsiteLanguage();
  const first = renderHook(useWebsiteLanguage);
  expect(first.result.current.brandName).toBe("YakRi");
  act(() => first.result.current.choose("ko"));
  expect(localStorage.getItem("yakri.website.language")).toBe("ko");
  first.unmount();
  const second = renderHook(useWebsiteLanguage);
  expect(second.result.current.brandName).toBe("약리");
});
it("synchronizes a second tab and falls back on clearing the preference", () => {
  const { result } = renderHook(useWebsiteLanguage);
  act(() => {
    localStorage.setItem("yakri.website.language", "en");
    window.dispatchEvent(
      new StorageEvent("storage", { key: "yakri.website.language" }),
    );
  });
  expect(result.current.brandName).toBe("YakRi");
  act(() => {
    localStorage.clear();
    window.dispatchEvent(new StorageEvent("storage", { key: null }));
  });
  expect(result.current.brandName).toBe("약리");
});
it("invalid saved language falls back to Korean", () => {
  localStorage.setItem("yakri.website.language", "invalid");
  const { result } = renderHook(useWebsiteLanguage);
  expect(result.current.brandName).toBe("약리");
});
it("blocked storage still allows changing the current brand", () => {
  vi.spyOn(Storage.prototype, "getItem").mockImplementation(() => {
    throw new Error("blocked");
  });
  vi.spyOn(Storage.prototype, "setItem").mockImplementation(() => {
    throw new Error("blocked");
  });
  const { result } = renderHook(useWebsiteLanguage);
  act(() => result.current.choose("en"));
  expect(result.current.brandName).toBe("YakRi");
});
