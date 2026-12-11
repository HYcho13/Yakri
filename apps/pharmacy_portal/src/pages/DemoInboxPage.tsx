import "./demo-inbox.css";
import { isLivePresentation } from "../features/presentation/LivePatientShell";
import { LocalizedContent } from "../features/localization/LocalizedContent";
import { PasswordField } from "../components/forms/PasswordField";
import { withDeadline } from "../services/supabaseClient";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  createDemoRepository,
  type DemoInquiry,
  type DemoRepository,
} from "../features/demo/demoRepository";

export function DemoInboxPage({ repository }: { repository?: DemoRepository }) {
  const embedded = isLivePresentation();
  const repo = useMemo(
    () => repository ?? createDemoRepository(),
    [repository],
  );
  const [signedIn, setSignedIn] = useState(false),
    [rows, setRows] = useState<DemoInquiry[]>([]);
  const [busy, setBusy] = useState(true),
    [error, setError] = useState("");
  const [email, setEmail] = useState(""),
    [password, setPassword] = useState("");
  const active = useRef(true),
    generation = useRef(0),
    request = useRef(0),
    cancelling = useRef(false);
  const load = useCallback(async () => {
    if (!repo || cancelling.current) return;
    const version = generation.current,
      run = ++request.current;
    setBusy(true);
    setError("");
    try {
      const ok = await withDeadline(repo.signedIn());
      if (
        !active.current ||
        version !== generation.current ||
        run !== request.current
      ) {
        return;
      }
      const data = ok ? await withDeadline(repo.list()) : [];
      if (
        active.current &&
        version === generation.current &&
        run === request.current
      ) {
        setSignedIn(ok);
        setRows(data);
      }
    } catch {
      if (
        active.current &&
        version === generation.current &&
        run === request.current
      ) {
        setError("내 문의 상태를 확인하지 못했어요. 다시 시도해 주세요.");
        setRows([]);
      }
    } finally {
      if (
        active.current &&
        version === generation.current &&
        run === request.current
      ) {
        setBusy(false);
      }
    }
  }, [repo]);
  useEffect(() => {
    active.current = true;
    void load();
    let timer: number | undefined;
    const unsubscribe = repo?.watchAuth(() => {
      generation.current++;
      cancelling.current = false;
      setRows([]);
      setSignedIn(false);
      setPassword("");
      setError("");
      window.clearTimeout(timer);
      timer = window.setTimeout(() => void load(), 0);
    });
    return () => {
      active.current = false;
      generation.current++;
      unsubscribe?.();
      window.clearTimeout(timer);
    };
  }, [repo, load]);
  useEffect(() => {
    if (!signedIn) return;
    const tick = () => {
      if (document.visibilityState !== "hidden") void load();
    };
    const timer = window.setInterval(tick, 2000);
    document.addEventListener("visibilitychange", tick);
    return () => {
      window.clearInterval(timer);
      document.removeEventListener("visibilitychange", tick);
    };
  }, [signedIn, load]);
  async function signIn() {
    if (!repo || busy) return;
    setBusy(true);
    setError("");
    try {
      await withDeadline(repo.signIn(email.trim(), password));
      setPassword("");
      await load();
    } catch {
      if (active.current) {
        setError("로그인하지 못했어요. 입력 정보와 연결을 확인해 주세요.");
        setBusy(false);
      }
    }
  }
  async function cancel(id: string) {
    if (!repo || busy || cancelling.current) return;
    const version = generation.current;
    cancelling.current = true;
    request.current++;
    setBusy(true);
    setError("");
    let failure = "";
    try {
      await withDeadline(repo.cancel(id));
    } catch (caught) {
      failure = caught instanceof Error
        ? caught.message
        : "취소 결과를 확인하지 못했어요.";
    }
    if (!active.current || version !== generation.current) return;
    cancelling.current = false;
    await load();
    if (active.current && version === generation.current && failure) {
      setError(failure);
    }
  }
  return (
    <LocalizedContent>
      {
        <main className="portalPage inboxPage contentWidth">
          <section className="portalState">
            {!embedded && <p className="eyebrow">MY INQUIRIES</p>}
            <h1>내 문의</h1>
            {!embedded && <a className="smallButton" href="#/pharmacy-workspace">
              약국 담당자 문의함 열기
            </a>}
            <p>
              앱과 같은 계정으로 로그인해 본인이 보낸 문의와 담당자의 응답을
              확인하세요.
            </p>
            {!embedded && <p>약국으로 들어온 문의는 담당자 문의함에서 확인합니다.</p>}
            {busy && !signedIn && (
              <p role="status">로그인 상태와 문의를 확인하고 있어요…</p>
            )}
            {!repo && <p role="alert">서버 연결 설정이 필요합니다.</p>}
            {!signedIn && repo && !busy && (
              <form
                className="authForm"
                onSubmit={(event) => {
                  event.preventDefault();
                  void signIn();
                }}
              >
                <label>
                  이메일
                  <input
                    type="email"
                    autoComplete="username"
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    required
                  />
                </label>
                <label>
                  비밀번호
                  <PasswordField
                    autoComplete="current-password"
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    required
                  />
                </label>
                <button
                  className="button primaryButton"
                  disabled={busy}
                  type="submit"
                >
                  내 문의 로그인
                </button>
              </form>
            )}
            {error && <p role="alert">{error}</p>}
            {signedIn && (
              <>
                <button
                  className="smallButton"
                  disabled={busy}
                  onClick={() => void load()}
                >
                  내 문의 새로고침
                </button>
                {!busy && !error && !rows.length && (
                  <p>
                    아직 보낸 문의가 없어요. 앱에서 약품·위치·약국을 선택해
                    문의를 보내 주세요.
                  </p>
                )}
                <div className="demoInboxList">
                  {rows.map((row) => {
                    const expired = Date.parse(row.expires_at) <= Date.now();
                    const responseExpiry = Date.parse(
                      row.response_expires_at ?? "",
                    );
                    const currentResponse = Number.isFinite(responseExpiry) &&
                      responseExpiry > Date.now();
                    const responseNotice = !Number.isFinite(responseExpiry)
                      ? "유효정보 확인 필요"
                      : "응답 만료 · 재확인 필요";
                    const waiting = row.status === "queued" ||
                      row.status === "received";
                    const responseItems = row.response_items ?? [];
                    const namesAlreadyShown = responseItems.length > 0 &&
                      responseItems.length === row.medicine_items.length &&
                      row.medicine_items.every((item, index) =>
                        item.displayName === responseItems[index]?.displayName
                      );
                    const status = row.status === "cancelled"
                      ? "취소된 문의"
                      : row.status === "responded"
                      ? currentResponse ? "응답 도착" : responseNotice
                      : expired
                      ? "미응답 · 문의 만료"
                      : "미응답";
                    const state = row.status === "responded" && currentResponse
                      ? "answered"
                      : expired || row.status === "cancelled" ||
                          row.status === "responded"
                      ? "inactive"
                      : "waiting";
                    return (
                      <article className="demoInboxItem" key={row.id}>
                        <header className="inboxItemHeader">
                          <h2>{row.pharmacy_name}</h2>
                          <p
                            className="inboxItemStatus"
                            data-state={state}
                            aria-live="polite"
                          >
                            {status}
                          </p>
                        </header>
                        {!namesAlreadyShown && (
                          <ul className="inboxMedicineList">
                            {row.medicine_items.map((item, index) => (
                              <li key={index}>{item.displayName}</li>
                            ))}
                          </ul>
                        )}
                        {row.response_items?.map((item, i) => (
                          <p className="inboxResponseItem" key={i}>
                            {item.displayName} · {!currentResponse
                              ? responseNotice
                              : item.status === "available"
                              ? "원처방약 보유 응답"
                              : item.status === "consultation_possible"
                              ? "동일성분 후보 약사 상담 가능"
                              : item.status === "unavailable"
                              ? "보유하지 않음 응답"
                              : "확인 필요"}
                          </p>
                        ))}
                        {row.response_origin === "staff_manual" && (
                          <p>약국 직접 응답</p>
                        )}
                        {row.response_origin === "demo_auto" && (
                          <small>
                            시연 환경의 자동 생성 응답입니다. 실제 재고 정보가
                            아닙니다.
                          </small>
                        )}
                        {row.responded_at && (
                          <p>
                            응답 시각:{" "}
                            {new Date(row.responded_at).toLocaleString("ko-KR")}
                          </p>
                        )}
                        {row.response_expires_at && (
                          <p>
                            응답 유효 시각:{" "}
                            {new Date(row.response_expires_at).toLocaleString(
                              "ko-KR",
                            )}
                          </p>
                        )}
                        <p>
                          접수:{" "}
                          {new Date(row.created_at).toLocaleString("ko-KR")}
                        </p>
                        <details className="inboxItemDetails">
                          <summary>문의 번호 확인</summary>
                          <small>문의 번호: {row.id}</small>
                        </details>
                        <div className="inquiryOwnerActions">
                          {row.status === "queued" && !expired && (
                            <button
                              className="smallButton"
                              disabled={busy}
                              onClick={() => void cancel(row.id)}
                            >
                              문의 취소
                            </button>
                          )}
                          {row.status === "received" && !expired && (
                            <p>담당자가 수신한 문의는 취소할 수 없어요.</p>
                          )}
                          {waiting && !expired && (
                            <p>
                              기다리기 어려우면 약국에 전화로 직접 확인해
                              주세요.
                            </p>
                          )}
                          <a
                            className="smallButton"
                            target="_blank"
                            rel="noopener noreferrer"
                            href={`https://map.kakao.com/link/search/${
                              encodeURIComponent(row.pharmacy_name)
                            }`}
                          >
                            약국 전화·위치 확인
                          </a>
                          <a className="smallButton" href="#/web?view=patient">
                            다른 약국 확인하기
                          </a>
                        </div>
                      </article>
                    );
                  })}
                </div>
              </>
            )}
          </section>
        </main>
      }
    </LocalizedContent>
  );
}
