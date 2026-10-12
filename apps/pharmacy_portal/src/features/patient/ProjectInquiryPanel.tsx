import { LocalizedContent } from "../localization/LocalizedContent";
import { useCallback, useEffect, useRef, useState } from "react";
import { withDeadline } from "../../services/supabaseClient";
import type { DemoInquiry } from "../demo/demoRepository";
import type { MedicineResult } from "./patientRepository";
import type {
  ProjectPharmacy,
  ProjectPharmacyRepository,
} from "./projectPharmacyRepository";
const responseLabels: Record<string, string> = {
  available: "확인됨",
  unavailable: "없음",
  checking: "추가 확인 필요",
};
export function ProjectInquiryPanel({
  repository,
  medicine,
}: {
  repository: ProjectPharmacyRepository;
  medicine: MedicineResult;
}) {
  const [pharmacies, setPharmacies] = useState<ProjectPharmacy[]>([]);
  const [selected, setSelected] = useState("");
  const [record, setRecord] = useState<DemoInquiry | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);
  const alive = useRef(true);
  const sending = useRef(false);
  const refresh = useCallback(async () => {
    if (!record) return;
    try {
      const next = await withDeadline(repository.fetch(record.id));
      if (alive.current) {
        setRecord(next);
        setError("");
      }
    } catch (e) {
      if (alive.current) setError((e as Error).message);
    }
  }, [record?.id, repository]);
  const load = useCallback(() => {
    setLoading(true);
    setError("");
    repository
      .list()
      .then((rows) => {
        if (alive.current) {
          setPharmacies(rows);
          setSelected(rows[0]?.pharmacy_id ?? "");
        }
      })
      .catch((e) => {
        if (alive.current) setError((e as Error).message);
      })
      .finally(() => {
        if (alive.current) setLoading(false);
      });
  }, [repository]);
  useEffect(() => {
    alive.current = true;
    load();
    return () => {
      alive.current = false;
    };
  }, [load]);
  useEffect(() => {
    if (!record) return;
    const timer = window.setInterval(() => {
      if (document.visibilityState === "visible") void refresh();
    }, 5000);
    return () => window.clearInterval(timer);
  }, [record?.id, refresh]);
  async function send() {
    if (sending.current || !selected || record) return;
    sending.current = true;
    setBusy(true);
    setError("");
    try {
      const saved = await repository.send(selected, medicine);
      if (alive.current) setRecord(saved);
    } catch (e) {
      if (alive.current) setError((e as Error).message);
    } finally {
      sending.current = false;
      if (alive.current) setBusy(false);
    }
  }
  async function cancel() {
    if (sending.current || !record || record.status !== "queued") return;
    sending.current = true;
    setBusy(true);
    setError("");
    try {
      const next = await withDeadline(repository.cancel(record.id));
      if (alive.current) setRecord(next);
    } catch (e) {
      await refresh();
      if (alive.current) setError((e as Error).message);
    } finally {
      sending.current = false;
      if (alive.current) setBusy(false);
    }
  }
  if (loading)
    return (
      <LocalizedContent>
        {<p role="status">연결된 약국 확인 중…</p>}
      </LocalizedContent>
    );
  if (!pharmacies.length && !error) return null;
  const stale =
    record?.status === "responded" &&
    (!record.response_expires_at ||
      Date.parse(record.response_expires_at) <= Date.now());
  const expired =
    record &&
    record.status !== "responded" &&
    Date.parse(record.expires_at) <= Date.now();
  return (
    <LocalizedContent>
      {
        <section className="regionFallback" aria-label="연결된 약국 문의">
          <h3>{record ? record.pharmacy_name : "연결된 약국에 문의하기"}</h3>
          {error && (
            <p role="alert">
              {error}
              {!pharmacies.length && (
                <button className="smallButton" onClick={load}>
                  다시 확인
                </button>
              )}
            </p>
          )}
          {!record ? (
            <>
              <label className="regionSelect">
                약국 선택
                <select
                  value={selected}
                  onChange={(e) => setSelected(e.target.value)}
                  disabled={busy}
                >
                  {pharmacies.map((p) => (
                    <option key={p.pharmacy_id} value={p.pharmacy_id}>
                      {p.display_name}
                    </option>
                  ))}
                </select>
              </label>
              <p>선택한 약품 정보를 담당자에게 전달합니다.</p>
              <button
                className="button primaryButton"
                disabled={!selected || busy}
                onClick={() => void send()}
              >
                {busy ? "전송 중…" : "선택한 약국에 문의 보내기"}
              </button>
            </>
          ) : (
            <>
              <p role="status">
                {record.status === "cancelled"
                  ? "문의가 취소되었어요"
                  : stale
                    ? "응답 재확인이 필요해요"
                    : expired
                      ? "문의 시간이 만료되었어요"
                      : record.status === "responded"
                        ? "담당자가 응답했어요"
                        : record.status === "received"
                          ? "담당자가 문의를 확인했어요"
                          : "문의 접수 완료 · 담당자 확인 대기"}
              </p>
              <p>문의 번호 {record.id.slice(0, 8).toUpperCase()}</p>
              {record.responded_at && (
                <p>
                  응답 시각 {new Date(record.responded_at).toLocaleString()}
                </p>
              )}
              {record.response_expires_at && (
                <p>
                  유효 시각{" "}
                  {new Date(record.response_expires_at).toLocaleString()}
                </p>
              )}
              {!stale && record.status === "responded" && (
                <ul>
                  {record.response_items?.map((r, i) => (
                    <li key={i}>
                      {r.displayName} ·{" "}
                      {responseLabels[r.status] ?? "확인 필요"}
                    </li>
                  ))}
                </ul>
              )}
              {record.status === "queued" && !expired && (
                <button
                  className="smallButton"
                  disabled={busy}
                  onClick={() => void cancel()}
                >
                  {busy ? "취소 중…" : "문의 취소"}
                </button>
              )}
              {record.status === "received" && !expired && (
                <p>담당자가 수신한 문의는 취소할 수 없어요.</p>
              )}
              <button
                className="smallButton"
                disabled={busy}
                onClick={() => void refresh()}
              >
                상태 다시 확인
              </button>
              <a className="linkButton" href="#/inbox">
                내 문의함 보기
              </a>
            </>
          )}
        </section>
      }
    </LocalizedContent>
  );
}
