import { LocalizedContent } from "../features/localization/LocalizedContent";
import { useEffect, useMemo, useRef, useState } from "react";
import {
  createEmailVerificationRepository,
  type EmailVerificationRepository,
} from "../features/patient/emailVerificationRepository";
import { authCallbackMessage } from "../features/patient/authCallback";

type Phase = "checking" | "confirmed" | "unconfirmed" | "expired" | "failed";
export function EmailVerificationPage({
  repository,
  audience,
}: {
  repository?: EmailVerificationRepository | null;
  audience?: "patient" | "staff";
} = {}) {
  const [context] = useState(() => ({
    staff:
      audience === "staff" ||
      (audience === undefined &&
        new URLSearchParams(window.location.search).get("auth_callback") ===
          "staff"),
    error: authCallbackMessage(window.location.search, window.location.hash),
  }));
  const repo = useMemo(
    () =>
      repository === undefined
        ? createEmailVerificationRepository()
        : repository,
    [repository],
  );
  const [phase, setPhase] = useState<Phase>(
    context.error ? "expired" : "checking",
  );
  const [attempt, setAttempt] = useState(0);
  const titleRef = useRef<HTMLHeadingElement>(null);
  useEffect(() => {
    if (context.error) return;
    let active = true;
    setPhase("checking");
    if (!repo) {
      setPhase("failed");
      return;
    }
    const timer = window.setTimeout(() => {
      if (active) {
        active = false;
        setPhase("failed");
      }
    }, 15000);
    repo
      .verifyCurrentEmail()
      .then((state) => {
        if (active)
          setPhase(state === "confirmed" ? "confirmed" : "unconfirmed");
      })
      .catch(() => {
        if (active) setPhase("failed");
      })
      .finally(() => window.clearTimeout(timer));
    return () => {
      active = false;
      window.clearTimeout(timer);
    };
  }, [repo, attempt, context.error]);
  useEffect(() => {
    if (phase !== "checking") titleRef.current?.focus();
  }, [phase]);

  const complete = phase === "confirmed";
  const title = {
    checking: "이메일 인증을 확인하고 있어요",
    confirmed: "이메일 인증이 완료됐어요",
    unconfirmed: "이메일 인증을 마쳐 주세요",
    expired: "인증 링크를 다시 받아 주세요",
    failed: "인증 상태를 확인하지 못했어요",
  }[phase];
  const description = {
    checking: "잠시만 기다려 주세요. 안전하게 계정 상태를 확인하고 있습니다.",
    confirmed: context.staff
      ? "이메일 확인이 끝났습니다. 이제 약국 정보와 담당자 증빙을 등록해 주세요."
      : "이메일 확인이 끝났습니다. 약리에서 약품과 주변 약국을 확인해 보세요.",
    unconfirmed:
      "현재 브라우저에서 인증된 계정을 확인하지 못했어요. 최신 인증 메일을 열거나, 이미 인증했다면 로그인해 주세요.",
    expired: context.error,
    failed:
      "연결 상태를 확인하고 다시 시도해 주세요. 이미 인증했다면 로그인해서 계속할 수 있어요.",
  }[phase];
  const next = context.staff ? "#/pharmacy-workspace" : "#/web";
  return (
    <LocalizedContent>
      {
        <main className="contentWidth emailVerificationPage">
          <section
            className={`emailVerificationPanel emailVerification-${phase}`}
            aria-busy={phase === "checking"}
          >
            <p className="eyebrow">YAKRI · EMAIL VERIFICATION</p>
            <div className="emailVerificationSymbol" aria-hidden="true">
              {phase === "checking" ? (
                <span className="emailVerificationSpinner" />
              ) : complete ? (
                <svg viewBox="0 0 48 48">
                  <path
                    d="m12 25 8 8 16-18"
                    fill="none"
                    stroke="currentColor"
                    strokeWidth="4"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  />
                </svg>
              ) : (
                <span>!</span>
              )}
            </div>
            <div role="status" aria-live="polite">
              <h1 ref={titleRef} tabIndex={-1}>
                {title}
              </h1>
              <p className="emailVerificationDescription">{description}</p>
            </div>
            {complete && (
              <ol
                className="emailVerificationSteps"
                aria-label="가입 진행 상태"
              >
                <li>계정 생성</li>
                <li aria-current="step">이메일 인증 완료</li>
                <li>{context.staff ? "약국 정보 등록" : "약리 이용"}</li>
              </ol>
            )}
            {phase !== "checking" && (
              <div className="emailVerificationActions">
                {complete ? (
                  <a className="button primaryButton" href={next}>
                    {context.staff ? "약국 정보 등록하기" : "약리 시작하기"}
                    <span aria-hidden="true"> →</span>
                  </a>
                ) : (
                  <>
                    {phase === "failed" && (
                      <button
                        className="button primaryButton"
                        onClick={() => setAttempt((n) => n + 1)}
                      >
                        인증 상태 다시 확인
                      </button>
                    )}
                    <a
                      className={
                        phase === "failed"
                          ? "smallButton"
                          : "button primaryButton"
                      }
                      href={next}
                    >
                      로그인 · 인증 메일 다시 받기
                    </a>
                  </>
                )}
              </div>
            )}
            {complete && context.staff && (
              <p className="emailVerificationNote">
                이메일 인증과 약국 담당자 승인은 별도 단계입니다.
              </p>
            )}
            <a className="emailVerificationHome" href="#/">
              약리 소개로 돌아가기
            </a>
          </section>
        </main>
      }
    </LocalizedContent>
  );
}
