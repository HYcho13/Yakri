import { useEffect, useRef, useState } from "react";
import { LocalizedContent } from "../localization/LocalizedContent";
import {
  createEvidenceReviewRepository,
  type EvidenceReceipt,
  type EvidenceReviewRepository,
} from "./consentEvidenceRepository";
const accountTypeLabel: Record<string, string> = {
  admin: "관리자 계정",
  pharmacy: "약국 계정",
  pharmacy_applicant: "약국 가입 신청 계정",
  user: "일반 사용자 계정",
};
function receivedAtLabel(value: string) {
  const date = new Date(value);
  return Number.isNaN(date.valueOf())
    ? value
    : `${new Intl.DateTimeFormat("ko-KR", {
        timeZone: "Asia/Seoul",
        dateStyle: "medium",
        timeStyle: "short",
      }).format(date)} (한국 시간)`;
}
export function ConsentEvidenceReviewPanel({
  repository,
}: {
  repository?: EvidenceReviewRepository;
}) {
  const [repo] = useState(() => repository ?? createEvidenceReviewRepository());
  const [receipts, setReceipts] = useState<EvidenceReceipt[]>([]),
    [proof, setProof] = useState<EvidenceReceipt | null>(null),
    [image, setImage] = useState<string | null>(null),
    [reason, setReason] = useState(""),
    [error, setError] = useState(""),
    [busy, setBusy] = useState(false);
  const generation = useRef(0),
    objectUrl = useRef<string | null>(null),
    active = useRef(true);
  function clear() {
    generation.current++;
    if (objectUrl.current) URL.revokeObjectURL(objectUrl.current);
    objectUrl.current = null;
    if (active.current) {
      setProof(null);
      setImage(null);
    }
  }
  useEffect(() => {
    active.current = true;
    const hide = () => {
      clear();
      setBusy(false);
    };
    const visibility = () => {
      if (document.visibilityState === "hidden") hide();
    };
    window.addEventListener("blur", hide);
    document.addEventListener("visibilitychange", visibility);
    const off = repo?.watchAuth(() => {
      clear();
      setReceipts([]);
      setBusy(false);
    });
    return () => {
      active.current = false;
      clear();
      off?.();
      window.removeEventListener("blur", hide);
      document.removeEventListener("visibilitychange", visibility);
    };
  }, [repo]);
  useEffect(() => {
    if (!proof) return;
    const timer = window.setTimeout(clear, 55000);
    return () => window.clearTimeout(timer);
  }, [proof]);
  async function load() {
    if (!repo || busy || reason.trim().length < 5) return;
    clear();
    const gen = generation.current;
    setBusy(true);
    setError("");
    try {
      const next = await repo.list(reason.trim());
      if (active.current && gen === generation.current) setReceipts(next);
    } catch {
      if (active.current && gen === generation.current)
        setError(
          "동의 증빙을 확인하지 못했어요. 관리자 권한과 연결을 확인해 주세요.",
        );
    } finally {
      if (active.current && gen === generation.current) setBusy(false);
    }
  }
  async function read(id: string) {
    if (!repo || busy || reason.trim().length < 5) return;
    clear();
    const gen = generation.current;
    setBusy(true);
    setError("");
    try {
      const data = await repo.read(id, reason.trim());
      if (!active.current || gen !== generation.current) return;
      if (data.signature_base64) {
        const raw = atob(data.signature_base64);
        const bytes = Uint8Array.from(raw, (c) => c.charCodeAt(0));
        const url = URL.createObjectURL(
          new Blob([bytes], { type: "image/png" }),
        );
        objectUrl.current = url;
        setImage(url);
      }
      setProof(data.receipt);
    } catch {
      if (active.current && gen === generation.current)
        setError(
          "동의 증빙을 확인하지 못했어요. 관리자 권한과 연결을 확인해 주세요.",
        );
    } finally {
      if (active.current && gen === generation.current) setBusy(false);
    }
  }
  return (
    <LocalizedContent>
      <section
        className="consentEvidenceReview"
        aria-label="동의 서명 증빙 검토"
      >
        <h2>동의·서명 보관 내역</h2>
        <p>
          지정 관리자만 조회할 수 있습니다. 목록·원본 열람에는 사유가 필요하며 열람
          이력이 기록됩니다. 55초 또는 화면을 벗어나면 원본을 숨깁니다.
        </p>
        <p>
          실명은 약국 가입 신청서에 제출된 이름입니다. 일반 사용자 실명은 수집하지
          않습니다.
        </p>
        <label htmlFor="consent-review-reason">열람 사유</label>
        <input
          id="consent-review-reason"
          value={reason}
          maxLength={200}
          onChange={(e) => setReason(e.target.value)}
          placeholder="열람 목적을 5자 이상 입력해 주세요"
        />
        <button
          type="button"
          className="smallButton"
          disabled={busy || reason.trim().length < 5}
          onClick={() => void load()}
        >
          보관 내역 불러오기
        </button>
        {error && <p role="alert">{error}</p>}
        <ul>
          {receipts.map((r) => (
            <li key={r.id}>
              <div className="consentEvidenceIdentity">
                <strong translate="no">
                  {r.display_name || r.account_email || "계정명 미등록"}
                </strong>
                <span>{accountTypeLabel[r.account_type ?? "user"]}</span>
                {r.account_email && r.display_name && (
                  <small translate="no">{r.account_email}</small>
                )}
                <span>
                  실명(가입 신청서):{" "}
                  <b translate="no">{r.legal_name || "제출된 실명 없음"}</b>
                </span>
                <span>
                  {r.method === "handwritten" ? "서명 일시" : "동의 일시"}:{" "}
                  <time translate="no" dateTime={r.received_at}>
                    {receivedAtLabel(r.received_at)}
                  </time>
                </span>
                <span>
                  {r.method === "handwritten" && !r.signature_deleted_at
                    ? "서명 원본 보관 중"
                    : "서명 원본 없음"}
                </span>
                <details className="consentEvidenceIdentifiers">
                  <summary>기록 식별자</summary>
                  <small translate="no">계정 ID: {r.user_id}</small>
                  <small translate="no">증빙 ID: {r.id}</small>
                </details>
              </div>
              <button
                type="button"
                className="smallButton"
                disabled={busy || reason.trim().length < 5}
                onClick={() => void read(r.id)}
              >
                증빙 열람
              </button>
            </li>
          ))}
        </ul>
        {proof && (
          <div
            className="consentEvidenceProof"
            role="region"
            aria-label="동의 증빙 상세"
          >
            <button type="button" className="smallButton" onClick={clear}>
              증빙 닫기
            </button>
            <p translate="no">
              {proof.id} · {proof.received_at}
            </p>
            {image ? (
              <img src={image} alt="보관된 자필 서명 원본" />
            ) : (
              <p>보관된 서명 원본이 없습니다.</p>
            )}
            <h3>계정 동의 처리 이력</h3>
            <ul>
              {proof.agreement_events?.map((event, index) => (
                <li key={index}>
                  <span translate="no">
                    {event.document_type} · {event.document_version} ·{" "}
                    {event.occurred_at}
                  </span>
                  <span>{event.action === "withdrawn" ? "철회" : "동의"}</span>
                </li>
              ))}
            </ul>
            {proof.documents?.map((d) => (
              <details key={d.type}>
                <summary translate="no">
                  {d.title} · {d.version}
                </summary>
                <pre translate="no">{d.body}</pre>
              </details>
            ))}
          </div>
        )}
      </section>
    </LocalizedContent>
  );
}
