import {
  type CSSProperties,
  type Ref,
  useEffect,
  useRef,
  useState,
} from "react";
import tokens from "../../../../../design/tokens/tokens.json";
import "./presentation.css";

type Screen = "both" | "patient" | "terminal";
type Environment = "presentation" | "live" | "workflow";
type IconName =
  | "expand"
  | "close"
  | "both"
  | "patient"
  | "terminal"
  | "external"
  | "reset"
  | "clock"
  | "theme"
  | "arrow";
function Icon({ name }: { name: IconName }) {
  const paths: Record<IconName, string> = {
    expand: "M8 3H3v5m13-5h5v5M3 16v5h5m13-5v5h-5",
    close: "m6 6 12 12M6 18 18 6",
    both: "M3 5h18v14H3zM10 5v14",
    patient: "M7 2h10v20H7zM10 18h4",
    terminal: "M2 4h20v16H2zM18 10v4",
    external: "M14 3h7v7m0-7L10 14M9 3H3v18h18v-6",
    reset: "M3 10a9 9 0 1 1 2 8M3 3v7h7",
    clock: "M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18m0 4v5l3 2",
    theme: "M20 14A8 8 0 0 1 10 4a8 8 0 1 0 10 10Z",
    arrow: "M4 12h16m-6-6 6 6-6 6",
  };
  return (
    <svg
      aria-hidden="true"
      width="18"
      height="18"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.7"
      strokeLinecap="round"
      strokeLinejoin="round"
    >
      <path d={paths[name]} />
    </svg>
  );
}
function DeviceFrame({
  role,
  live = false,
  hidden,
  src,
  title,
  frameRef,
  onReady,
}: {
  role: "patient" | "terminal";
  live?: boolean;
  hidden: boolean;
  src: string;
  title: string;
  frameRef?: Ref<HTMLIFrameElement>;
  onReady?: (frame: HTMLIFrameElement) => void;
}) {
  const [ready, setReady] = useState(false);
  return (
    <article
      className={
        role === "patient" ? "presentationPatient" : "presentationTerminal"
      }
      hidden={hidden}
    >
      <header className="presentationDeviceHeading">
        <div className="presentationDeviceTitle">
          <span className="presentationRoleIcon">
            <Icon name={role} />
          </span>
          <div>
            <span className="presentationEyebrow">
              {role === "patient" ? "이용자" : "약국 담당자"}
            </span>
            <h2>{role === "patient" ? "환자 앱" : "약국 단말기"}</h2>
          </div>
        </div>
        <a
          href={src}
          target="_blank"
          rel="noreferrer"
          aria-label={`${live ? "서버 " : ""}${role === "patient" ? "환자 앱" : "약국 단말기"} 새 탭에서 열기`}
        >
          <Icon name="external" />
          <span>크게 보기</span>
        </a>
      </header>
      <div
        className={
          role === "patient" ? "presentationPhone" : "presentationTablet"
        }
      >
        <iframe
          ref={frameRef}
          src={src}
          title={title}
          onLoad={(event) => {
            setReady(true);
            onReady?.(event.currentTarget);
          }}
        />
      </div>
      <p className="presentationDeviceCaption">
        <span aria-hidden="true" />
        {ready
          ? live
            ? "로그인 후 연결된 약국에서 이용하세요"
            : role === "patient"
              ? "약품 선택부터 문의 결과 확인까지"
              : "도착한 문의에 직접 응답해 보세요"
          : "화면을 불러오는 중…"}
      </p>
    </article>
  );
}
export function PresentationPage() {
  const [screen, setScreen] = useState<Screen>("both");
  const [environment, setEnvironment] = useState<Environment>("presentation");
  const [liveOpened, setLiveOpened] = useState(false);
  const [workflowOpened, setWorkflowOpened] = useState(false);
  const [fullscreen, setFullscreen] = useState(false);
  const [dark, setDark] = useState(false);
  const [online, setOnline] = useState(() => navigator.onLine);
  const container = useRef<HTMLElement>(null);
  const patient = useRef<HTMLIFrameElement>(null);
  const terminal = useRef<HTMLIFrameElement>(null);
  const livePatient = useRef<HTMLIFrameElement>(null);
  const liveTerminal = useRef<HTMLIFrameElement>(null);
  const [session] = useState(
    () =>
      new URLSearchParams(window.location.hash.split("?")[1]).get("session") ||
      "rehearsal",
  );
  const query = `?session=${encodeURIComponent(session)}`;
  const palette = dark ? tokens.patientApp.dark : tokens.patientApp.light;
  const style = {
    "--presentation-canvas": palette.canvas,
    "--presentation-surface": palette.surface,
    "--presentation-soft": palette.surfaceMuted,
    "--presentation-ink": palette.textPrimary,
    "--presentation-muted": dark
      ? palette.onBandMuted
      : `color-mix(in srgb, ${tokens.presentation.muted} 88%, ${palette.textPrimary})`,
    "--presentation-blue": palette.accent,
    "--presentation-action": dark
      ? palette.accent
      : tokens.patientApp.brand.blueDeep,
    "--presentation-primary": tokens.patientApp.brand.blueDeep,
    "--presentation-on-primary": tokens.patientApp.light.onFillStrong,
    "--presentation-tint": palette.mintSoft,
    "--presentation-line": palette.border,
    "--presentation-frame": tokens.patientApp.brand.graphite,
    "--presentation-radius": `${tokens.patientApp.radius.card}px`,
    "--presentation-space": `${tokens.spacing.xl}px`,
    "--presentation-family": tokens.typography.primaryFamily,
    "--presentation-motion": `${tokens.motion.fastMs}ms`,
    "--presentation-target": `${tokens.presentation.touchTarget}px`,
  } as CSSProperties;
  function syncTheme(frame: HTMLIFrameElement | null) {
    frame?.contentWindow?.postMessage(
      { yakriPresentationTheme: true, dark },
      window.location.origin,
    );
  }
  useEffect(() => {
    const apply = (frame: HTMLIFrameElement | null) =>
      frame?.contentWindow?.postMessage(
        { yakriPresentationTheme: true, dark },
        window.location.origin,
      );
    const ready = (event: MessageEvent) => {
      if (
        event.origin !== window.location.origin ||
        event.data?.yakriPresentationReady !== true
      )
        return;
      for (const frame of [livePatient.current, liveTerminal.current])
        if (frame?.contentWindow === event.source) apply(frame);
    };
    for (const frame of [livePatient.current, liveTerminal.current])
      apply(frame);
    window.addEventListener("message", ready);
    return () => window.removeEventListener("message", ready);
  }, [dark]);
  useEffect(() => {
    const sync = () => {
      if (!document.fullscreenElement) setFullscreen(false);
    };
    const escape = (event: KeyboardEvent) => {
      if (event.key === "Escape") setFullscreen(false);
    };
    const connectivity = () => setOnline(navigator.onLine);
    document.addEventListener("fullscreenchange", sync);
    document.addEventListener("keydown", escape);
    window.addEventListener("online", connectivity);
    window.addEventListener("offline", connectivity);
    return () => {
      document.removeEventListener("fullscreenchange", sync);
      document.removeEventListener("keydown", escape);
      window.removeEventListener("online", connectivity);
      window.removeEventListener("offline", connectivity);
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
        /* Page expansion remains available. */
      }
    }
  }
  function selectEnvironment(value: Environment) {
    if (value === "live") setLiveOpened(true);
    if (value === "workflow") setWorkflowOpened(true);
    setEnvironment(value);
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
      style={style}
      className="presentationPage"
      data-fullscreen={fullscreen}
      data-theme={dark ? "dark" : "light"}
    >
      <a
        className="presentationSkip"
        href="#presentation-content"
        onClick={(event) => {
          event.preventDefault();
          const target = document.getElementById("presentation-content");
          target?.focus();
          target?.scrollIntoView?.({ block: "start" });
        }}
      >
        시연 화면으로 바로가기
      </a>
      <header className="presentationAppBar">
        <a
          className="presentationBrand"
          href="#/"
          aria-label="약리 서비스로 돌아가기"
        >
          <img src="/yakri-app-symbol.svg" width="34" height="34" alt="" />
          <strong>약리</strong>
          <span>서비스 시연</span>
        </a>
        <div className="presentationHeaderActions">
          <button
            className="presentationThemeButton"
            type="button"
            aria-label={dark ? "라이트 모드로 보기" : "다크 모드로 보기"}
            onClick={() => setDark((v) => !v)}
          >
            <Icon name="theme" />
          </button>
          <button
            className="presentationPrimary"
            type="button"
            onClick={() => void toggleFullscreen()}
          >
            <Icon name={fullscreen ? "close" : "expand"} />
            {fullscreen ? "전체화면 종료" : "발표용 전체화면"}
          </button>
        </div>
      </header>
      <div className="presentationContent">
        <section
          className="presentationIntro"
          aria-labelledby="presentation-title"
        >
          <div>
            <span className="presentationEyebrow">
              약국 방문 전, 약리로 먼저
            </span>
            <h1 id="presentation-title">
              문의부터 응답까지,
              <br />
              <em>함께 체험해 보세요.</em>
            </h1>
            <p>
              {environment === "presentation"
                ? "환자 앱과 약국 단말기를 나란히 보며 서비스의 흐름을 직접 경험해 보세요."
                : environment === "live"
                  ? "본인의 계정으로 로그인하고, 연결된 약국과 실제 문의를 주고받아 보세요."
                  : "환자와 약국 담당자가 만나는 화면과 업무 흐름을 살펴보세요."}
            </p>
          </div>
          <ol className="presentationJourney" aria-label="시연 순서">
            <li>
              <span>01</span>
              <strong>약품 선택</strong>
              <small>환자 앱에서 찾기</small>
            </li>
            <li aria-hidden="true" className="presentationJourneyArrow">
              <Icon name="arrow" />
            </li>
            <li>
              <span>02</span>
              <strong>약국 문의</strong>
              <small>직접 고른 약국으로</small>
            </li>
            <li aria-hidden="true" className="presentationJourneyArrow">
              <Icon name="arrow" />
            </li>
            <li>
              <span>03</span>
              <strong>응답 확인</strong>
              <small>담당자의 안내 확인</small>
            </li>
          </ol>
        </section>
        <nav className="presentationEnvironment" aria-label="시연 환경">
          {(
            [
              ["presentation", "서비스 체험"],
              ["live", "서버 연결"],
              ["workflow", "이용 흐름"],
            ] as const
          ).map(([value, title]) => (
            <button
              key={value}
              type="button"
              aria-pressed={environment === value}
              onClick={() => selectEnvironment(value)}
            >
              {title}
            </button>
          ))}
        </nav>
        {!online && (
          <p className="presentationNotice" role="status">
            인터넷 연결이 끊겼어요. 서버 기능은 연결을 복구한 뒤 이용해 주세요.
          </p>
        )}
        <section
          className="presentationWorkspace"
          id="presentation-content"
          tabIndex={-1}
          aria-label="시연 화면"
        >
          <div className="presentationWorkspaceBar">
            <div>
              <span className="presentationModeLabel">
                {environment === "presentation"
                  ? "체험 화면"
                  : environment === "live"
                    ? "서버 연결 화면"
                    : "서비스 흐름"}
              </span>
              <p>
                {environment === "presentation"
                  ? "두 화면이 같은 시연 문의를 주고받아요"
                  : environment === "live"
                    ? "환자와 담당자의 계정을 각각 사용해 주세요"
                    : "화면과 예외 처리까지 한눈에 확인해요"}
              </p>
            </div>
            {environment !== "workflow" && (
              <div
                className="presentationViewSwitch"
                role="group"
                aria-label="표시할 화면"
              >
                {(
                  [
                    ["both", "동시 시연", "both"],
                    ["patient", "환자 앱", "patient"],
                    ["terminal", "약국 단말기", "terminal"],
                  ] as const
                ).map(([value, title, icon]) => (
                  <button
                    key={value}
                    type="button"
                    aria-pressed={screen === value}
                    onClick={() => setScreen(value)}
                  >
                    <Icon name={icon} />
                    <span>{title}</span>
                  </button>
                ))}
              </div>
            )}
          </div>
          <section
            className="presentationStage"
            data-screen={screen}
            hidden={environment !== "presentation"}
            aria-label="연결된 전체 목업"
          >
            <DeviceFrame
              role="patient"
              hidden={screen === "terminal"}
              src={`/app/index.html${query}`}
              title="목업 기준 환자 앱"
              frameRef={patient}
            />
            <DeviceFrame
              role="terminal"
              hidden={screen === "patient"}
              src={`/terminal/index.html${query}`}
              title="목업 기준 약국 단말기"
              frameRef={terminal}
            />
          </section>
          {liveOpened && (
            <section
              className="presentationStage"
              data-screen={screen}
              hidden={environment !== "live"}
              aria-label="기존 서버 앱"
            >
              <DeviceFrame
                role="patient"
                live
                hidden={screen === "terminal"}
                src="/?presentation=live#/web?view=patient"
                title="서버 환자 앱"
                frameRef={livePatient}
                onReady={syncTheme}
              />
              <DeviceFrame
                role="terminal"
                live
                hidden={screen === "patient"}
                src="/terminal/index.html?mode=server"
                title="서버 약국 업무"
                frameRef={liveTerminal}
                onReady={syncTheme}
              />
            </section>
          )}
          {workflowOpened && (
            <div
              className="presentationWorkflowWrap"
              hidden={environment !== "workflow"}
            >
              <iframe
                className="presentationWorkflow"
                src="/workflow/index.html"
                title="약국 단말기 워크플로우"
              />
            </div>
          )}
          {environment === "presentation" && (
            <footer className="presentationRehearsalBar">
              <p>
                <span className="presentationSoftBadge">발표용 체험</span>상품
                주문·결제·배송·알림은 예시로 진행돼요.
              </p>
              <div>
                <button type="button" onClick={() => broadcast("expire")}>
                  <Icon name="clock" />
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
                  <Icon name="reset" />
                  시연 초기화
                </button>
              </div>
            </footer>
          )}
        </section>
        <footer className="presentationFootnote">
          <span>약국 직접 응답 · 응답 시각과 유효시간 확인</span>
          <span>최종 조제와 약사 상담은 방문 약국에서 확인해 주세요.</span>
        </footer>
      </div>
    </main>
  );
}
