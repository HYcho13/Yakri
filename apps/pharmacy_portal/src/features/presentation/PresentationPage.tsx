import { type CSSProperties, useEffect, useRef, useState } from "react";
import "./presentation.css";
import tokens from "../../../../../design/tokens/tokens.json";

type Screen = "both" | "patient" | "terminal";
type Environment = "presentation" | "live" | "workflow";
export function PresentationPage() {
  const [screen, setScreen] = useState<Screen>("both");
  const [environment, setEnvironment] = useState<Environment>("presentation");
  const [fullscreen, setFullscreen] = useState(false);
  const container = useRef<HTMLElement>(null);
  const patient = useRef<HTMLIFrameElement>(null);
  const terminal = useRef<HTMLIFrameElement>(null);
  const [session] = useState(
    () =>
      new URLSearchParams(window.location.hash.split("?")[1]).get("session") ||
      "rehearsal",
  );
  const nativePreviews = import.meta.env.VITE_YAKRI_FLUTTER_PREVIEWS === "true";
  const query = `?session=${encodeURIComponent(session)}`;
  useEffect(() => {
    const sync = () => {
      if (!document.fullscreenElement) setFullscreen(false);
    };
    const escape = (event: KeyboardEvent) => {
      if (event.key === "Escape") setFullscreen(false);
    };
    document.addEventListener("fullscreenchange", sync);
    document.addEventListener("keydown", escape);
    return () => {
      document.removeEventListener("fullscreenchange", sync);
      document.removeEventListener("keydown", escape);
    };
  }, []);
  async function toggleFullscreen() {
    if (fullscreen) {
      if (document.fullscreenElement) await document.exitFullscreen();
      setFullscreen(false);
    } else {
      setFullscreen(true);
      try {
        await container.current?.requestFullscreen?.();
      } catch {
        /* The page itself expands when browser fullscreen is unavailable. */
      }
    }
  }
  function broadcast(action: "reset" | "expire") {
    for (const frame of [patient.current, terminal.current])
      frame?.contentWindow?.postMessage(
        { yakriPresentation: true, action },
        window.location.origin,
      );
  }
  return (
    <main
      ref={container}
      style={
        {
          "--presentation-blue": tokens.presentation.primary,
          "--presentation-group": tokens.presentation.group,
          "--presentation-ink": tokens.presentation.text,
        } as CSSProperties
      }
      className="presentationPage"
      data-fullscreen={fullscreen}
    >
      <header className="presentationHeading">
        <div>
          <span>YAKRI · PRESENTATION</span>
          <h1>약리 서비스 시연</h1>
          <p>
            {environment === "presentation"
              ? "환자 앱과 약국 단말기가 같은 합성 문의를 주고받습니다. 상품 주문과 알림은 발표용 체험입니다."
              : environment === "live"
                ? "기존 서버의 QA 계정과 승인된 약국으로 문의를 확인합니다."
                : "목업의 화면과 예외 처리를 정리한 업무 흐름입니다."}
          </p>
        </div>
        <button type="button" onClick={() => void toggleFullscreen()}>
          {fullscreen ? "전체화면 종료" : "발표용 전체화면"}
        </button>
      </header>
      <nav className="presentationToolbar" aria-label="시연 환경">
        {(
          [
            ["presentation", "전체 목업 시연"],
            ["live", "기존 서버 앱"],
            ["workflow", "워크플로우"],
          ] as const
        ).map(([value, title]) => (
          <button
            key={value}
            type="button"
            aria-pressed={environment === value}
            onClick={() => setEnvironment(value)}
          >
            {title}
          </button>
        ))}
        <span className="presentationToolbarSpace" />
        {environment !== "workflow" && (
          <>
            <div role="group" aria-label="표시할 화면">
              {(
                [
                  ["both", "동시 시연"],
                  ["patient", "환자 앱"],
                  ["terminal", "약국 단말기"],
                ] as const
              ).map(([value, title]) => (
                <button
                  key={value}
                  type="button"
                  aria-pressed={screen === value}
                  onClick={() => setScreen(value)}
                >
                  {title}
                </button>
              ))}
            </div>
            {environment === "presentation" && (
              <>
                <button type="button" onClick={() => broadcast("expire")}>
                  응답 만료
                </button>
                <button
                  type="button"
                  onClick={() => {
                    if (
                      window.confirm(
                        "합성 문의·재고·단골·주문을 초기화할까요? 실제 서버 데이터는 바뀌지 않습니다.",
                      )
                    )
                      broadcast("reset");
                  }}
                >
                  시연 초기화
                </button>
              </>
            )}
          </>
        )}
      </nav>
      <section
        className="presentationStage"
        data-screen={screen}
        hidden={environment !== "presentation"}
        aria-label="연결된 전체 목업"
      >
        <article className="presentationPatient" hidden={screen === "terminal"}>
          <header>
            <h2>환자 앱</h2>
            <a
              href={`/app/index.html${query}`}
              target="_blank"
              rel="noreferrer"
            >
              새 탭에서 열기 ↗
            </a>
          </header>
          <div className="presentationPhone">
            <iframe
              ref={patient}
              src={`/app/index.html${query}`}
              title="목업 기준 환자 앱"
            />
          </div>
        </article>
        <article className="presentationTerminal" hidden={screen === "patient"}>
          <header>
            <h2>약국 단말기</h2>
            <a
              href={`/terminal/index.html${query}`}
              target="_blank"
              rel="noreferrer"
            >
              새 탭에서 열기 ↗
            </a>
          </header>
          <div className="presentationTablet">
            <iframe
              ref={terminal}
              src={`/terminal/index.html${query}`}
              title="목업 기준 약국 단말기"
            />
          </div>
        </article>
      </section>
      {environment === "live" && (
        <section
          className="presentationStage"
          data-screen={screen}
          aria-label="기존 서버 앱"
        >
          <article
            className="presentationPatient"
            hidden={screen === "terminal"}
          >
            <header>
              <h2>서버 환자 앱</h2>
            </header>
            <div className="presentationPhone">
              <iframe
                src={nativePreviews ? "/live-app/" : "/#/web?view=patient"}
                title="서버 환자 앱"
              />
            </div>
          </article>
          <article
            className="presentationTerminal"
            hidden={screen === "patient"}
          >
            <header>
              <h2>서버 약국 업무</h2>
            </header>
            <div className="presentationTablet">
              <iframe
                src={
                  nativePreviews ? "/live-terminal/" : "/#/pharmacy-workspace"
                }
                title="서버 약국 업무"
              />
            </div>
          </article>
        </section>
      )}
      {environment === "workflow" && (
        <iframe
          className="presentationWorkflow"
          src="/workflow/index.html"
          title="약국 단말기 워크플로우"
        />
      )}
    </main>
  );
}
