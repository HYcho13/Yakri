import { useCallback, useEffect, useState } from "react";
export type WebsiteLanguage = "ko" | "en";
const storageKey = "yakri.website.language";
const brandNames = { ko: "약리", en: "YakRi" } as const;
function readLanguage(): WebsiteLanguage {
  try {
    return localStorage.getItem(storageKey) === "en" ? "en" : "ko";
  } catch {
    return "ko";
  }
}
/** Only brand/display language is currently localized; the main Korean content keeps its document language. */
export function initializeWebsiteLanguage() {
  document.documentElement.dataset.language = readLanguage();
}
export function useWebsiteLanguage() {
  const [language, setLanguage] = useState<WebsiteLanguage>(readLanguage);
  useEffect(() => {
    document.documentElement.dataset.language = language;
  }, [language]);
  useEffect(() => {
    const sync = (event: StorageEvent) => {
      if (event.key === storageKey || event.key === null)
        setLanguage(readLanguage());
    };
    window.addEventListener("storage", sync);
    return () => window.removeEventListener("storage", sync);
  }, []);
  const choose = useCallback((next: WebsiteLanguage) => {
    try {
      localStorage.setItem(storageKey, next);
    } catch {
      /* Keep the current selection usable when storage is blocked. */
    }
    setLanguage(next);
  }, []);
  return { language, brandName: brandNames[language], choose };
}
