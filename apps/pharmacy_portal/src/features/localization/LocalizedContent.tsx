import {
  cloneElement,
  isValidElement,
  type ReactNode,
  type ReactElement,
} from "react";
import { translateUI } from "./translateUI";
import { useWebsiteLanguage, type WebsiteLanguage } from "./websiteLanguage";
const displayProps = new Set([
  "aria-label",
  "aria-description",
  "placeholder",
  "title",
  "alt",
  "text",
  "label",
  "description",
  "caption",
  "heading",
]);
function localize(node: ReactNode, language: WebsiteLanguage): ReactNode {
  if (typeof node === "string") return translateUI(node, language);
  if (Array.isArray(node))
    return node.map((child) => localize(child, language));
  if (!isValidElement(node)) return node;
  const element = node as ReactElement<Record<string, unknown>>;
  const props = element.props;
  // Legal originals, required confirmation tokens and canonical data opt out.
  if (props.translate === "no" || props["data-localize"] === "off") return node;
  const next: Record<string, unknown> = {};
  for (const prop of displayProps) {
    if (typeof props[prop] === "string")
      next[prop] = translateUI(props[prop], language);
  }
  if (props.children !== undefined)
    next.children = localize(props.children as ReactNode, language);
  // Clone React descriptions, never mounted DOM, form values, refs, handlers or IDs.
  return cloneElement(element, next);
}
/** Each component owns its render boundary. Component types and input nodes stay stable. */
export function LocalizedContent({ children }: { children: ReactNode }) {
  const { language } = useWebsiteLanguage();
  return <>{language === "ko" ? children : localize(children, language)}</>;
}
