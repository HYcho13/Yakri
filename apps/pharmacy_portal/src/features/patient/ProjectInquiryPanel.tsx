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
  available: "원처방약 보유 응답",
  consultation_possible: "동일성분 후보 약사 상담 가능",
  unavailable: "보유하지 않음 응답",
  checking: "확인 필요",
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
  const [recovery, setRecovery] = useState(false);
  const [recoveryConfirmed, setRecoveryConfirmed] = useState(false);
  const alive = useRef(true);
  const sending = useRef(false);
  const identityGeneration = useRef(0);
  const currentIdentity = useRef<string | null>(null);
  const refresh = useCallback(async () => {
    if (!record) return;
    const generation = identityGeneration.current;
    try {
      const next = await withDeadline(repository.fetch(record.id));
      if (alive.current && generation === identityGeneration.current) {
        setRecord(next);
        setError("");
      }
    } catch (e) {
      if (alive.current && generation === identityGeneration.current) {
        setError((e as Error).message);
      }
    }
  }, [record?.id, repository]);
  const load = useCallback(() => {
    const generation = identityGeneration.current;
    setLoading(true);
    setError("");
    repository
      .list()
      .then((rows) => {
        if (alive.current && generation === identityGeneration.current) {
          setPharmacies(rows);
          setSelected(rows[0]?.pharmacy_id ?? "");
        }
      })
      .catch((e) => {
        if (alive.current && generation === identityGeneration.current) {
          setError((e as Error).message);
        }
      })
      .finally(() => {
        if (alive.current && generation === identityGeneration.current) {
          setLoading(false);
        }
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
    let previous: string | null | undefined;
    return repository.watchIdentity?.((current) => {
      if (current === previous) return;
      previous = current;
      currentIdentity.current = current;
      identityGeneration.current++;
      sending.current = false;
      setRecord(null);
      setPharmacies([]);
      setSelected("");
      setError("");
      setBusy(false);
      setRecovery(false);
      setRecoveryConfirmed(false);
      if (current) load();
      else setLoading(false);
    });
  }, [repository, load]);
  useEffect(() => {
    if (!record || !repository.acknowledge) return;
    let frame = 0;
    let active = true;
    const acknowledgeAfterDisplay = () => {
      if (!active || document.visibilityState !== "visible" || frame) return;
      frame = window.requestAnimationFrame(() => {
        frame = window.requestAnimationFrame(() => {
          frame = 0;
          if (active && document.visibilityState === "visible") {
            const generation = identityGeneration.current;
            void repository.acknowledge?.(record.id, currentIdentity.current)
              .catch(() => {
                if (active && generation === identityGeneration.current) {
                  setError(
                    "문의는 접수됐지만 브라우저의 재시도 정보를 정리하지 못했어요. 새 문의 전 문의 기록을 확인해 주세요.",
                  );
                }
              });
          }
        });
      });
    };
    acknowledgeAfterDisplay();
    document.addEventListener("visibilitychange", acknowledgeAfterDisplay);
    return () => {
      active = false;
      document.removeEventListener("visibilitychange", acknowledgeAfterDisplay);
      if (frame) window.cancelAnimationFrame(frame);
    };
  }, [record?.id, repository]);
  useEffect(() => {
    if (!record) return;
    const timer = window.setInterval(() => {
      if (document.visibilityState === "visible") void refresh();
    }, 1000);
    return () => window.clearInterval(timer);
  }, [record?.id, refresh]);
  async function send() {
    if (sending.current || !selected || record) return;
    const generation = identityGeneration.current;
    sending.current = true;
    setBusy(true);
    setError("");
    try {
      const saved = await repository.send(selected, medicine);
      if (alive.current && generation === identityGeneration.current) {
        setRecord(saved);
      }
    } catch (e) {
      if (alive.current && generation === identityGeneration.current) {
        setError((e as Error).message);
      }
    } finally {
      if (generation === identityGeneration.current) {
        sending.current = false;
        if (alive.current) setBusy(false);
      }
    }
  }
  async function clearUnresolved() {
    if (!repository.clearUnresolved || !recoveryConfirmed || busy) return;
    const generation = identityGeneration.current;
    const owner = currentIdentity.current;
    setBusy(true);
    setError("");
    try {
      await repository.clearUnresolved(owner);
      if (alive.current && generation === identityGeneration.current) {
        setRecovery(false);
        setRecoveryConfirmed(false);
      }
    } catch (e) {
      if (alive.current && generation === identityGeneration.current) {
        setError((e as Error).message);
      }
    } finally {
      if (alive.current && generation === identityGeneration.current) {
        setBusy(false);
      }
    }
  }
  async function cancel() {
    if (sending.current || !record || record.status !== "queued") return;
    const generation = identityGeneration.current;
    sending.current = true;
    setBusy(true);
    setError("");
    try {
      const next = await withDeadline(repository.cancel(record.id));
      if (alive.current && generation === identityGeneration.current) {
        setRecord(next);
      }
    } catch (e) {
      if (generation === identityGeneration.current) {
        await refresh();
        if (alive.current && generation === identityGeneration.current) {
          setError((e as Error).message);
        }
      }
    } finally {
      if (generation === identityGeneration.current) {
        sending.current = false;
        if (alive.current) setBusy(false);
      }
    }
  }
  if (loading) {
    return (
      <LocalizedContent>
        {<p role="status">연결된 약국 확인 중…</p>}
      </LocalizedContent>
    );
  }
  if (!pharmacies.length && !error) return null;
  const stale = record?.status === "responded" &&
    (!record.response_expires_at ||
      Date.parse(record.response_expires_at) <= Date.now());
  const expired = record &&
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
          {!record
            ? (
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
                {repository.clearUnresolved && (
                  <div>
                    <button
                      type="button"
                      className="smallButton"
                      disabled={busy}
                      onClick={() => {
                        setRecovery(!recovery);
                        setRecoveryConfirmed(false);
                      }}
                    >
                      이전 미확인 요청 관리
                    </button>
                    {recovery && (
                      <div>
                        <p>
                          먼저 내 문의 기록에서 접수 여부를 확인해 주세요. 이
                          계정과 브라우저에 저장된 미확인 요청을 지운 뒤 다시
                          보내면 이미 접수된 문의가 중복될 수 있어요.
                        </p>
                        <a href="#/inbox">내 문의 기록 확인</a>
                        <label>
                          <input
                            type="checkbox"
                            checked={recoveryConfirmed}
                            onChange={(e) =>
                              setRecoveryConfirmed(e.target.checked)}
                            disabled={busy}
                          />{" "}
                          기록을 확인했고 중복 접수 가능성을 이해했어요
                        </label>
                        <button
                          type="button"
                          className="smallButton"
                          disabled={busy || !recoveryConfirmed}
                          onClick={() => void clearUnresolved()}
                        >
                          이전 미확인 요청 지우기
                        </button>
                      </div>
                    )}
                  </div>
                )}
                <button
                  className="button primaryButton"
                  disabled={!selected || busy}
                  onClick={() => void send()}
                >
                  {busy ? "전송 중…" : "선택한 약국에 문의 보내기"}
                </button>
              </>
            )
            : (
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
                {record.response_origin === "staff_manual" && record.status === "responded" && (
                  <small>약국 직접 응답</small>
                )}
                {record.response_origin === "demo_auto" && (
                  <small>
                    시연 환경의 자동 생성 응답입니다. 실제 재고 정보가 아닙니다.
                  </small>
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
