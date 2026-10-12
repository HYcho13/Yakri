import { LocalizedContent } from "../localization/LocalizedContent";
import { PasswordField } from "../../components/forms/PasswordField";
import { PharmacistApplicationPanel } from "./PharmacistApplicationPanel";
import { type FormEvent, useEffect, useState } from "react";
import type {
  StaffRegistration,
  StaffWorkspaceRepository,
} from "./staffWorkspaceRepository";
import { authCallbackMessage } from "../patient/authCallback";

export function StaffEnrollmentPanel({
  repo,
  email,
  onRefresh,
  initialMode = "login",
}: {
  repo: StaffWorkspaceRepository;
  email: string | null;
  onRefresh: () => Promise<void>;
  initialMode?: "login" | "signup";
}) {
  const [mode, setMode] = useState(initialMode);
  const [login, setLogin] = useState("");
  const [password, setPassword] = useState("");
  const [terms, setTerms] = useState(false),
    [privacy, setPrivacy] = useState(false);
  const [busy, setBusy] = useState(false),
    [wait, setWait] = useState(0);
  const [message, setMessage] = useState(() =>
    authCallbackMessage(window.location.search, window.location.hash),
  );
  const [error, setError] = useState("");
  const [registration, setRegistration] = useState<StaffRegistration | null>(
    null,
  );
  const [ready, setReady] = useState(false),
    [agreed, setAgreed] = useState(false),
    [retry, setRetry] = useState(0);

  useEffect(() => {
    if (wait <= 0) return;
    const timer = window.setTimeout(() => setWait((n) => n - 1), 1000);
    return () => window.clearTimeout(timer);
  }, [wait]);
  useEffect(() => {
    let active = true;
    setReady(false);
    setRegistration(null);
    setAgreed(false);

    setTerms(false);
    setPrivacy(false);
    if (!email) return;
    Promise.all([repo.registration(), repo.hasRequiredAgreements()])
      .then(([request, accepted]) => {
        if (!active) return;
        setRegistration(request);
        setAgreed(accepted);
        setReady(true);
      })
      .catch(() => {
        if (active)
          setError("신청 상태를 확인하지 못했어요. 다시 확인해 주세요.");
      });
    return () => {
      active = false;
    };
  }, [repo, email, retry]);

  async function submitAuth(event: FormEvent) {
    event.preventDefault();
    if (busy) return;
    if (mode === "signup" && (!terms || !privacy)) {
      setError("필수 약관에 동의해 주세요.");
      return;
    }
    setBusy(true);
    setError("");
    setMessage("");
    try {
      if (mode === "signup") {
        const result = await repo.signUp(login.trim(), password);
        setPassword("");
        if (result === "verify-email") {
          setMode("login");
          setWait(60);
          setMessage(
            "인증 메일을 보냈어요. 최신 메일의 링크를 열면 약국 정보 등록으로 이어집니다.",
          );
          return;
        }
        await repo.acceptRequiredAgreements();
      } else {
        await repo.signIn(login.trim(), password);
        setPassword("");
      }
      await onRefresh();
    } catch {
      setError(
        "인증을 완료하지 못했어요. 입력 정보를 확인하거나 인증 메일을 다시 받아 주세요.",
      );
    } finally {
      setBusy(false);
    }
  }
  async function resend() {
    if (busy || wait > 0) return;
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(login.trim())) {
      setError("담당자 이메일을 먼저 입력해 주세요.");
      return;
    }
    setBusy(true);
    setError("");
    try {
      await repo.resendConfirmation(login.trim());
      setWait(60);
      setMessage(
        "인증이 필요한 계정이면 새 메일이 발송돼요. 가장 최근 메일을 확인해 주세요.",
      );
    } catch {
      setError("인증 메일을 보내지 못했어요. 잠시 후 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  async function accept() {
    if (busy || !terms || !privacy) return;
    setBusy(true);
    setError("");
    try {
      await repo.acceptRequiredAgreements();
      setAgreed(await repo.hasRequiredAgreements());
    } catch {
      setError("동의를 저장하지 못했어요. 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  const checks = (
    <div className="patientAccountChecks">
      <label>
        <input
          type="checkbox"
          checked={terms}
          onChange={(e) => setTerms(e.target.checked)}
        />
        <a
          href={repo.legalUrl("terms")}
          target="_blank"
          rel="noopener noreferrer"
        >
          서비스 이용약관
        </a>{" "}
        동의 (필수)
      </label>
      <label>
        <input
          type="checkbox"
          checked={privacy}
          onChange={(e) => setPrivacy(e.target.checked)}
        />
        <a
          href={repo.legalUrl("privacy")}
          target="_blank"
          rel="noopener noreferrer"
        >
          개인정보 처리방침
        </a>{" "}
        동의 (필수)
      </label>
    </div>
  );
  return (
    <LocalizedContent>
      {
        <section className="staffEnrollment panelReveal">
          <p className="portalPrivacyNote">
            계정 생성 → 이메일 인증 → 약국 정보 등록 → 담당자 검토
          </p>
          {message && <p role="status">{message}</p>}
          {error && <p role="alert">{error}</p>}
          {!email ? (
            <>
              <h2>
                {mode === "signup"
                  ? "약국 담당자 회원가입"
                  : "약국 담당자 로그인"}
              </h2>
              <p>
                이미 YakRi 계정이 있으면 같은 이메일로 로그인해 약국 정보를
                등록할 수 있어요.
              </p>
              <form className="authForm" onSubmit={submitAuth}>
                <label>
                  담당자 이메일
                  <input
                    type="email"
                    autoComplete="username"
                    required
                    disabled={busy}
                    value={login}
                    onChange={(e) => setLogin(e.target.value)}
                  />
                </label>
                <label>
                  비밀번호
                  <PasswordField
                    required
                    minLength={mode === "signup" ? 8 : undefined}
                    autoComplete={
                      mode === "signup" ? "new-password" : "current-password"
                    }
                    disabled={busy}
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                  />
                </label>
                {mode === "signup" && checks}
                <button
                  className="button primaryButton"
                  disabled={busy || (mode === "signup" && (!terms || !privacy))}
                >
                  {busy
                    ? "처리 중…"
                    : mode === "signup"
                      ? "담당자 계정 만들기"
                      : "약국 담당자 로그인"}
                </button>
              </form>
              <div className="staffEnrollmentActions">
                <button
                  type="button"
                  className="smallButton"
                  disabled={busy}
                  onClick={() => {
                    setMode(mode === "signup" ? "login" : "signup");
                    setError("");
                  }}
                >
                  {mode === "signup"
                    ? "이미 계정이 있어요 · 로그인"
                    : "약국 담당자로 회원가입"}
                </button>
                <button
                  type="button"
                  className="smallButton"
                  disabled={busy || wait > 0}
                  onClick={resend}
                >
                  {wait > 0 ? `${wait}초 후 다시 받기` : "인증 메일 다시 받기"}
                </button>
              </div>
            </>
          ) : (
            <>
              <h2>담당자 확인이 필요합니다</h2>
              {!ready && <p role="status">신청·동의 상태를 확인하고 있어요.</p>}
              {ready && !agreed && (
                <div className="patientAccountConsent">
                  <p>약국 정보 등록 전에 필수 약관을 확인해 주세요.</p>
                  {checks}
                  <button
                    className="button primaryButton"
                    disabled={busy || !terms || !privacy}
                    onClick={accept}
                  >
                    동의하고 약국 정보 등록
                  </button>
                </div>
              )}
              {ready &&
                registration?.status === "rejected" &&
                registration.review_note && (
                  <p role="status">보완 안내: {registration.review_note}</p>
                )}
              {ready &&
              agreed &&
              ((registration?.status === "pending" &&
                registration.evidence_complete === true) ||
                registration?.status === "approved") ? (
                <div className="staffApprovalState">
                  <h3>
                    {registration.status === "pending"
                      ? "약국 담당자 신청 검토 중"
                      : "등록 검토 완료 · 업무 권한 연결 대기"}
                  </h3>
                  <p>
                    {registration.pharmacy_name} · {registration.address}
                  </p>
                  <p>면허 번호: ••••{registration.credential_last4}</p>
                  {registration.review_note && (
                    <p>검토 안내: {registration.review_note}</p>
                  )}
                  <p>
                    가입·번호 입력만으로 약국 업무 권한이 승인되지는 않습니다.
                  </p>
                </div>
              ) : (
                ready &&
                agreed && (
                  <PharmacistApplicationPanel
                    repo={repo}
                    email={email}
                    onSubmitted={async () => {
                      setReady(false);
                      setRetry((n) => n + 1);
                      await onRefresh();
                    }}
                  />
                )
              )}
              <button
                className="smallButton"
                type="button"
                disabled={busy}
                onClick={() => {
                  setError("");
                  setRetry((n) => n + 1);
                  void onRefresh();
                }}
              >
                승인 상태 다시 확인
              </button>
            </>
          )}
        </section>
      }
    </LocalizedContent>
  );
}
