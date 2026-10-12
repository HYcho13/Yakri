import english from "./en.json";
import type { WebsiteLanguage } from "./websiteLanguage";
const messages: Readonly<Record<string, string>> = english;
const normalize = (text: string) => text.replace(/\s+/g, " ").trim();
const templates = Object.entries(messages)
  .filter(([key]) => key.includes("{0}"))
  .map(([key, translation]) => {
    const parts = key.split(/\{\d+\}/);
    const pattern = parts
      .map((part) => part.replace(/[.*+?^${}()|[\]\\]/g, "\\$&"))
      .join("(.+?)");
    return { pattern: new RegExp(`^${pattern}$`), translation };
  });
/** Translate presentation text only; unknown official data stays verbatim. */
export function translateUI(text: string, language: WebsiteLanguage): string {
  if (language === "ko" || !/[가-힣]/.test(text)) return text;
  const key = normalize(text);
  const exact = messages[key];
  if (exact !== undefined)
    return `${/^\s/.test(text) && !/^\s/.test(exact) ? " " : ""}${exact}${/\s$/.test(text) && !/\s$/.test(exact) ? " " : ""}`;
  for (const { pattern, translation } of templates) {
    const match = key.match(pattern);
    if (match)
      return translation.replace(
        /\{(\d+)\}/g,
        (_, index: string) => match[Number(index) + 1] ?? "",
      );
  }
  return text;
}
