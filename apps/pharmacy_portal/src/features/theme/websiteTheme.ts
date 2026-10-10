import { useCallback, useEffect, useState } from "react";
export type WebsiteThemeChoice = "light" | "dark" | "system";
export type WebsiteTheme = "light" | "dark";
const storageKey = "yakri.website.theme";
function readChoice(): WebsiteThemeChoice {
  try {
    const value = localStorage.getItem(storageKey);
    return value === "dark" || value === "system" ? value : "light";
  } catch {
    return "light";
  }
}
function resolve(choice: WebsiteThemeChoice): WebsiteTheme {
  return choice === "system"
    ? typeof window.matchMedia === "function" &&
      window.matchMedia("(prefers-color-scheme: dark)").matches
      ? "dark"
      : "light"
    : choice;
}
function apply(theme: WebsiteTheme) {
  const root = document.documentElement;
  root.dataset.theme = theme;
  root.style.colorScheme = theme;
  const color = getComputedStyle(root).getPropertyValue("--canvas").trim();
  if (color)
    document
      .querySelector('meta[name="theme-color"]')
      ?.setAttribute("content", color);
  document
    .querySelector('link[rel="icon"]')
    ?.setAttribute("href", `/yakri-brandmark-${theme}.png`);
}
/** Apply the saved preference before React renders; new visitors start in white mode. */
export function initializeWebsiteTheme() {
  apply(resolve(readChoice()));
}
export function useWebsiteTheme() {
  const [choice, setChoice] = useState<WebsiteThemeChoice>(readChoice);
  const [theme, setTheme] = useState<WebsiteTheme>(() => resolve(choice));
  useEffect(() => {
    const media =
      typeof window.matchMedia === "function"
        ? window.matchMedia("(prefers-color-scheme: dark)")
        : null;
    const sync = () => {
      const next = resolve(choice);
      apply(next);
      setTheme(next);
    };
    sync();
    media?.addEventListener?.("change", sync);
    return () => media?.removeEventListener?.("change", sync);
  }, [choice]);
  useEffect(() => {
    const onStorage = (event: StorageEvent) => {
      if (event.key === storageKey || event.key === null)
        setChoice(readChoice());
    };
    window.addEventListener("storage", onStorage);
    return () => window.removeEventListener("storage", onStorage);
  }, []);
  const choose = useCallback((value: WebsiteThemeChoice) => {
    try {
      localStorage.setItem(storageKey, value);
    } catch {
      /* The current page still updates when storage is unavailable. */
    }
    setChoice(value);
  }, []);
  return { choice, theme, choose };
}
