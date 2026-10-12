import { useCallback, useSyncExternalStore } from "react";
export type WebsiteLanguage = "ko" | "en";
const storageKey = "yakri.website.language";
const changeEvent = "yakri:language-change";
const brandNames = { ko: "약리", en: "YakRi" } as const;
let inMemoryLanguage: WebsiteLanguage = "ko";
function readLanguage(): WebsiteLanguage {
  try {
    return localStorage.getItem(storageKey) === "en" ? "en" : "ko";
  } catch {
    return inMemoryLanguage;
  }
}
function applyLanguage(language: WebsiteLanguage) {
  document.documentElement.dataset.language = language;
  document.documentElement.lang = language;
}
function subscribe(notify: () => void) {
  const sync = () => {
    applyLanguage(readLanguage());
    notify();
  };
  const storage = (event: StorageEvent) => {
    if (event.key === storageKey || event.key === null) sync();
  };
  window.addEventListener(changeEvent, sync);
  window.addEventListener("storage", storage);
  return () => {
    window.removeEventListener(changeEvent, sync);
    window.removeEventListener("storage", storage);
  };
}
/** One shared preference updates all render boundaries, including lazy routes. */
export function initializeWebsiteLanguage() {
  applyLanguage(readLanguage());
}
export function useWebsiteLanguage() {
  const language = useSyncExternalStore(
    subscribe,
    readLanguage,
    () => "ko" as const,
  );
  const choose = useCallback((next: WebsiteLanguage) => {
    inMemoryLanguage = next;
    try {
      localStorage.setItem(storageKey, next);
    } catch {
      /* Session-only preference. */
    }
    applyLanguage(next);
    window.dispatchEvent(new Event(changeEvent));
  }, []);
  return { language, brandName: brandNames[language], choose };
}
export function websiteLocale() {
  return readLanguage() === "en" ? "en-US" : "ko-KR";
}
