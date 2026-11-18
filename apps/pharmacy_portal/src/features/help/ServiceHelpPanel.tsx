import { useEffect, useId, useLayoutEffect, useRef, useState } from "react";
import { createPortal } from "react-dom";
import {
  SERVICE_HELP_CONTENT_VERSION,
  serviceHelpCopy,
  type ServiceHelpLanguage,
  serviceHelpTopics,
} from "./serviceHelpContent";
import { prefersReducedMotion, websiteMotion } from "../motion/websiteMotion";
import "./service-help.css";
import {
  classifyServiceHelp,
  type HelpIntent,
  serviceHelpResponse,
} from "./serviceHelpIntent";

type HelpMessage = { id: number; key: HelpIntent };
export function ServiceHelpPanel(
  { open, onClose, language = "ko" }: {
    open: boolean;
    onClose: () => void;
    language?: ServiceHelpLanguage;
  },
) {
  const copy = serviceHelpCopy[language === "en" ? "en" : "ko"];
  const titleId = useId(), scopeId = useId();
  const panel = useRef<HTMLDivElement>(null),
    closeButton = useRef<HTMLButtonElement>(null),
    lastAnswer = useRef<HTMLDivElement>(null);
  const close = useRef(onClose), sequence = useRef(0);
  const [present, setPresent] = useState(open);
  const visible = open || present;
  useEffect(() => {
    if (open) {
      setPresent(true);
      return;
    }
    if (prefersReducedMotion()) {
      setPresent(false);
      return;
    }
    const timer = window.setTimeout(
      () => setPresent(false),
      websiteMotion.helpExit,
    );
    return () => window.clearTimeout(timer);
  }, [open]);
  const [messages, setMessages] = useState<HelpMessage[]>([]);
  const [question, setQuestion] = useState("");
  useEffect(() => {
    close.current = onClose;
  }, [onClose]);
  useEffect(() => {
    if (!open) {
      setMessages([]);
      setQuestion("");
      sequence.current = 0;
      return;
    }
  }, [open]);
  useLayoutEffect(() => {
    if (!visible) return;
    const previous = document.activeElement instanceof HTMLElement
      ? document.activeElement
      : null;
    const oldOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    closeButton.current?.focus();
    const handleKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        event.preventDefault();
        event.stopPropagation();
        close.current();
        return;
      }
      if (event.key !== "Tab" || !panel.current) return;
      const controls = Array.from(
        panel.current.querySelectorAll<HTMLElement>(
          'button:not(:disabled),input:not(:disabled),a[href], [tabindex="0"]',
        ),
      );
      const first = controls[0], last = controls.at(-1);
      if (!first || !last) return;
      const outside = !panel.current.contains(document.activeElement);
      if (event.shiftKey && (document.activeElement === first || outside)) {
        event.preventDefault();
        last.focus();
      } else if (
        !event.shiftKey && (document.activeElement === last || outside)
      ) {
        event.preventDefault();
        first.focus();
      }
    };
    document.addEventListener("keydown", handleKey, true);
    return () => {
      document.removeEventListener("keydown", handleKey, true);
      document.body.style.overflow = oldOverflow;
      if (previous?.isConnected) previous.focus();
    };
  }, [visible]);
  useEffect(() => {
    if (open && messages.length) {
      lastAnswer.current?.scrollIntoView?.({
        block: "nearest",
        behavior: "auto",
      });
    }
  }, [open, messages]);
  if (!visible) return null;
  return createPortal(
    <div
      className="serviceHelpOverlay"
      data-state={open ? "open" : "closing"}
      style={{
        "--help-enter": `${websiteMotion.helpEnter}ms`,
        "--help-exit": `${websiteMotion.helpExit}ms`,
      } as React.CSSProperties}
      onMouseDown={(event) => {
        if (event.target === event.currentTarget) close.current();
      }}
    >
      <div
        className="serviceHelpPanel"
        ref={panel}
        role="dialog"
        aria-modal="true"
        aria-labelledby={titleId}
        aria-describedby={scopeId}
      >
        <header className="serviceHelpHeader">
          <div>
            <h2 id={titleId}>{copy.title}</h2>
            <p>{copy.subtitle}</p>
          </div>
          <button
            type="button"
            ref={closeButton}
            className="serviceHelpClose"
            aria-label={copy.close}
            onClick={() => close.current()}
          >
            ×
          </button>
        </header>
        <p className="serviceHelpScope" id={scopeId}>{copy.scope}</p>
        <div className="serviceHelpScroll">
          <div
            className="serviceHelpConversation"
            role="log"
            aria-label={copy.conversation}
            aria-live="polite"
            aria-relevant="additions"
          >
            <div className="serviceHelpAnswer">{copy.welcome}</div>
            {messages.map((message, index) => {
              const topic = serviceHelpResponse(message.key, language);
              if (!topic) return null;
              return (
                <div className="serviceHelpExchange" key={message.id}>
                  <div className="serviceHelpQuestion">
                    <span className="serviceHelpSrOnly">{copy.you}:</span>
                    {topic.question}
                  </div>
                  <div
                    className="serviceHelpAnswer"
                    ref={index === messages.length - 1 ? lastAnswer : undefined}
                  >
                    <span className="serviceHelpSrOnly">{copy.answer}:</span>
                    <p>{topic.answer}</p>
                    {topic.action && (
                      <a
                        href={topic.action.route === "#/web"
                          ? "#/web?view=patient"
                          : topic.action.route}
                        onClick={() => close.current()}
                      >
                        {topic.action.label}
                        <span aria-hidden="true">→</span>
                      </a>
                    )}
                  </div>
                </div>
              );
            })}
          </div>
          <form
            className="serviceHelpComposer"
            onSubmit={(event) => {
              event.preventDefault();
              if (!question.trim()) return;
              const message = {
                id: ++sequence.current,
                key: classifyServiceHelp(question),
              };
              setMessages((old) => [...old, message].slice(-8));
              setQuestion("");
            }}
          >
            <label htmlFor={`${titleId}-question`}>
              {language === "en"
                ? "Ask about using YakRi"
                : "서비스 사용 방법 질문"}
            </label>
            <div>
              <input
                id={`${titleId}-question`}
                value={question}
                maxLength={200}
                autoComplete="off"
                spellCheck={false}
                placeholder={language === "en"
                  ? "How do I import CSV?"
                  : "예: 재고 CSV는 어디서 올려요?"}
                aria-describedby={`${titleId}-privacy`}
                onChange={(event) => setQuestion(event.target.value)}
              />
              <button type="submit" disabled={!question.trim()}>
                {language === "en" ? "Send" : "보내기"}
              </button>
            </div>
            <small id={`${titleId}-privacy`}>
              {language === "en"
                ? "Local service guide · no generative AI. Original questions are not kept in the conversation. Leave out personal details."
                : "기기 내 사용 안내 · 생성형 AI가 아닙니다. 질문 원문은 대화에 남기지 않아요. 개인정보는 제외해 주세요."}
            </small>
          </form>
          <section className="serviceHelpTopics" aria-label={copy.topics}>
            <h3>{copy.topics}</h3>
            <div>
              {serviceHelpTopics(language).map((topic) => (
                <button
                  key={topic.key}
                  type="button"
                  onClick={() => {
                    const message = { id: ++sequence.current, key: topic.key };
                    setMessages((old) => [...old, message].slice(-8));
                  }}
                >
                  {topic.question}
                </button>
              ))}
            </div>
          </section>
        </div>
        <footer className="serviceHelpFooter">
          <small>{copy.version} {SERVICE_HELP_CONTENT_VERSION}</small>
          <button
            type="button"
            onClick={() => setMessages([])}
            disabled={!messages.length}
          >
            {copy.reset}
          </button>
        </footer>
      </div>
    </div>,
    document.body,
  );
}
