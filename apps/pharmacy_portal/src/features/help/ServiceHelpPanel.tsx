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
  { open, onClose, language = "ko", mode = "modal" }: {
    open: boolean;
    onClose: () => void;
    language?: ServiceHelpLanguage;
    mode?: "modal" | "docked";
  },
) {
  const copy = serviceHelpCopy[language === "en" ? "en" : "ko"];
  const docked = mode === "docked";
  const title = docked
    ? (language === "en" ? "YakRi Guide" : "약리 길잡이")
    : copy.title;
  const titleId = useId(), scopeId = useId();
  const panel = useRef<HTMLDivElement>(null),
    closeButton = useRef<HTMLButtonElement>(null),
    scroll = useRef<HTMLDivElement>(null),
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
    if (!open) return;
    setMessages([]);
    setQuestion("");
    sequence.current = 0;
  }, [open]);
  useLayoutEffect(() => {
    if (!visible) return;
    const previous = document.activeElement instanceof HTMLElement
      ? document.activeElement
      : null;
    const oldOverflow = document.body.style.overflow;
    if (!docked) document.body.style.overflow = "hidden";
    const openedPanel = panel.current;
    closeButton.current?.focus();
    const handleKey = (event: KeyboardEvent) => {
      if (event.key === "Escape" && (!docked || openedPanel?.contains(document.activeElement))) {
        event.preventDefault();
        event.stopPropagation();
        close.current();
        return;
      }
      if (docked || event.key !== "Tab" || !panel.current) return;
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
      if (!docked) document.body.style.overflow = oldOverflow;
      const active = document.activeElement;
      if (previous?.isConnected &&
        (!docked || active === document.body || openedPanel?.contains(active))
      ) previous.focus();
    };
  }, [visible, docked]);
  useEffect(() => {
    if (!open) return;
    if (docked && scroll.current) {
      const scroller = scroll.current;
      const answer = lastAnswer.current;
      scroller.scrollTo?.({
        top: answer ? scroller.scrollTop + answer.getBoundingClientRect().top -
          scroller.getBoundingClientRect().top - 16 : 0,
        behavior: answer && !prefersReducedMotion() ? "smooth" : "auto",
      });
    } else if (messages.length) {
      lastAnswer.current?.scrollIntoView?.({ block: "nearest", behavior: "auto" });
    }
  }, [open, docked, messages]);
  if (!visible) return null;
  const addTopic = (key: HelpIntent) => {
    const message = { id: ++sequence.current, key };
    setMessages(old => [...old, message].slice(-8));
  };
  const topics = serviceHelpTopics(language);
  const starterTopics = [
    { key: "medicine-search", ko: "약품 찾기", en: "Find a medicine" },
    { key: "inquiry-records", ko: "내 문의 확인", en: "Check my inquiries" },
    { key: "location", ko: "주변 약국 찾기", en: "Find pharmacies" },
  ] as const;

  const composer = (
    <form
      className="serviceHelpComposer"
      onSubmit={(event) => {
        event.preventDefault();
        if (!question.trim()) return;
        addTopic(classifyServiceHelp(question));
        setQuestion("");
      }}
    >
      <label className={docked ? "serviceHelpSrOnly" : undefined} htmlFor={`${titleId}-question`}>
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
          placeholder={docked
            ? (language === "en" ? "Type a question…" : "질문을 입력해 주세요")
            : (language === "en" ? "How do I import CSV?" : "예: 재고 CSV는 어디서 올려요?")}
          aria-describedby={`${titleId}-privacy`}
          onChange={(event) => setQuestion(event.target.value)}
        />
        <button type="submit" disabled={!question.trim()}>
          {language === "en" ? "Send" : "보내기"}
        </button>
      </div>
      <small className={docked ? "serviceHelpSrOnly" : undefined} id={`${titleId}-privacy`}>
        {language === "en"
          ? "Local service guide · no generative AI. Original questions are not kept in the conversation. Leave out personal details."
          : "기기 내 사용 안내 · 생성형 AI가 아닙니다. 질문 원문은 대화에 남기지 않아요. 개인정보는 제외해 주세요."}
      </small>
      {docked && <p className="serviceHelpDockPrivacy">
        {language === "en" ? "Leave out personal details and prescription text." : "개인정보와 처방전 내용은 입력하지 마세요."}
      </p>}
    </form>
  );
  return createPortal(
    <div
      className={docked ? "serviceHelpDock" : "serviceHelpOverlay"}
      data-state={open ? "open" : "closing"}
      style={{
        "--help-enter": `${websiteMotion.helpEnter}ms`,
        "--help-exit": `${websiteMotion.helpExit}ms`,
      } as React.CSSProperties}
      onMouseDown={(event) => {
        if (!docked && event.target === event.currentTarget) close.current();
      }}
    >
      <div
        className="serviceHelpPanel"
        ref={panel}
        role="dialog"
        aria-modal={docked ? undefined : true}
        aria-labelledby={titleId}
        aria-describedby={scopeId}
      >
        <header className="serviceHelpHeader">
          <div className={docked ? "serviceHelpDockIdentity" : undefined}>
            {docked && <img src="/yakri-brandmark.png" alt="" width="32" height="32" />}
            <div>
              <h2 id={titleId}>{title}</h2>
              <p>{docked ? (language === "en" ? "Using YakRi" : "서비스 이용 안내") : copy.subtitle}</p>
            </div>
          </div>
          {docked && messages.length > 0 && <button type="button" className="serviceHelpDockReset"
            onClick={() => { closeButton.current?.focus(); setMessages([]); setQuestion(""); }}>
            {copy.reset}
          </button>}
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
        <p className={docked ? "serviceHelpSrOnly" : "serviceHelpScope"} id={scopeId}>{copy.scope}</p>
        <div className="serviceHelpScroll" ref={scroll}>
          <div
            className="serviceHelpConversation"
            role="log"
            aria-label={copy.conversation}
            aria-live="polite"
            aria-relevant="additions"
          >
            {(!docked || !messages.length) && <div className={docked ? "serviceHelpAnswer serviceHelpWelcome" : "serviceHelpAnswer"}>{docked
              ? (language === "en" ? "Hi! How can I help you use YakRi?" : "안녕하세요! 약리에서 무엇을 도와드릴까요?")
              : copy.welcome}</div>}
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
          {!docked && composer}
          {docked ? (
            <div className="serviceHelpDockPrompts">
              {!messages.length && <div className="serviceHelpDockChips">
                {starterTopics.map(topic => <button key={topic.key} type="button" onClick={() => {
                  closeButton.current?.focus({ preventScroll: true });
                  addTopic(topic.key);
                }}>
                  {language === "en" ? topic.en : topic.ko}
                  <span aria-hidden="true">↗</span>
                </button>)}
              </div>}
              <details>
                <summary>{language === "en" ? "Frequently asked questions" : "자주 묻는 질문"}<span aria-hidden="true" /></summary>
                <div className="serviceHelpDockTopicList">
                  {topics.map(topic => <button key={topic.key} type="button" onClick={event => {
                    addTopic(topic.key);
                    const list = event.currentTarget.closest("details");
                    if (list) {
                      list.open = false;
                      list.querySelector("summary")?.focus({preventScroll: true});
                    }
                  }}>{topic.question}</button>)}
                </div>
              </details>
            </div>
          ) : (
            <section className="serviceHelpTopics" aria-label={copy.topics}>
              <h3>{copy.topics}</h3>
              <div>
                {topics.map(topic => <button key={topic.key} type="button" onClick={() => addTopic(topic.key)}>
                  {topic.question}
                </button>)}
              </div>
            </section>
          )}
        </div>
        {docked && composer}
        {!docked && <footer className="serviceHelpFooter">
          <small>{copy.version} {SERVICE_HELP_CONTENT_VERSION}</small>
          <button
            type="button"
            onClick={() => setMessages([])}
            disabled={!messages.length}
          >
            {copy.reset}
          </button>
        </footer>}
      </div>
    </div>,
    document.body,
  );
}
