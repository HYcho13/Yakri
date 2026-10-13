import { LocalizedContent } from "../localization/LocalizedContent";
import { useEffect, useRef, useState } from "react";
import { withDeadline } from "../../services/supabaseClient";
import {
  createProjectPharmacyRepository,
  type ProjectClaim,
  type ProjectClaimProof,
  type ProjectPharmacyRepository,
} from "../patient/projectPharmacyRepository";
export function ProjectClaimsPanel({
  repository,
}: {
  repository?: ProjectPharmacyRepository;
}) {
  const [repo] = useState(
    () => repository ?? createProjectPharmacyRepository(),
  );
  const [claims, setClaims] = useState<ProjectClaim[]>([]);
  const [selectedId, setSelectedId] = useState("");
  const [filter, setFilter] = useState<
    "all" | "pending" | "approved" | "rejected"
  >("all");
  const [rejectNote, setRejectNote] = useState("");
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");
  const [busy, setBusy] = useState(false);
  const [checks, setChecks] = useState<Record<string, boolean>>({});
  const [loading, setLoading] = useState(true);
  const [revision, setRevision] = useState(0);
  const acting = useRef(false);
  const [proof, setProof] = useState<ProjectClaimProof | null>(null),
    [reading, setReading] = useState(false);
  const proofGeneration = useRef(0);
  useEffect(() => {
    proofGeneration.current++;
    setProof(null);
    setChecks({});
    setReading(false);
    return () => {
      proofGeneration.current++;
    };
  }, [selectedId, filter, revision]);
  useEffect(() => {
    const hide = () => {
      if (document.visibilityState === "hidden") {
        proofGeneration.current++;
        setProof(null);
        setChecks({});
        setReading(false);
      }
    };
    document.addEventListener("visibilitychange", hide);
    return () => document.removeEventListener("visibilitychange", hide);
  }, []);
  useEffect(() => {
    if (!proof) return;
    const timer = window.setTimeout(() => {
      setProof(null);
      setChecks({});
    }, 55000);
    return () => window.clearTimeout(timer);
  }, [proof]);
  useEffect(() => {
    let active = true;
    setLoading(true);
    setError("");
    setChecks({});
    if (repo)
      withDeadline(repo.claims())
        .then((rows) => {
          if (active) {
            setClaims(rows);
            setSelectedId((current) =>
              rows.some((r) => r.id === current)
                ? current
                : (rows[0]?.id ?? ""),
            );
          }
        })
        .catch((e) => {
          if (active) {
            setError(e.message);
            setClaims([]);
          }
        })
        .finally(() => {
          if (active) setLoading(false);
        });
    return () => {
      active = false;
    };
  }, [repo, revision]);
  if (!repo) return null;
  const rows = claims.filter(
    (c) =>
      filter === "all" ||
      (filter === "approved"
        ? !!c.pharmacy_id
        : filter === "rejected"
          ? c.claim_status === "rejected"
          : !c.pharmacy_id && c.claim_status !== "rejected"),
  );
  const selected = rows.find((c) => c.id === selectedId) ?? rows[0];
  const pending = claims.filter(
    (c) => !c.pharmacy_id && c.claim_status !== "rejected",
  ).length;
  async function readProof(id: string) {
    if (!repo?.readProof || reading) return;
    const gen = ++proofGeneration.current;
    setReading(true);
    setError("");
    try {
      const data = await withDeadline(repo.readProof(id));
      if (gen === proofGeneration.current) setProof(data);
    } catch (e) {
      if (gen === proofGeneration.current) setError((e as Error).message);
    } finally {
      if (gen === proofGeneration.current) setReading(false);
    }
  }
  async function connect(claim: ProjectClaim) {
    if (
      !repo ||
      acting.current ||
      claim.proof_complete === false ||
      (!claim.pharmacy_id && !checks[claim.id])
    )
      return;
    acting.current = true;
    setBusy(true);
    setError("");
    setNotice("");
    try {
      if (!claim.pharmacy_id)
        await withDeadline(repo.connect(claim.id, claim.review_version ?? 0));
      const updated = await withDeadline(repo.claims());
      setClaims(updated);
      setChecks({});
      setNotice(
        claim.pharmacy_id
          ? updated.some((item) => item.id === claim.id && item.pharmacy_id)
            ? "승인 상태를 다시 확인했어요. 프로젝트 약국 연결이 유지되고 있습니다."
            : "연결 상태가 변경됐어요. 신청 내용을 다시 검토해 주세요."
          : "검토를 완료하고 약국을 승인했어요.",
      );
    } catch (e) {
      setError((e as Error).message);
    } finally {
      acting.current = false;
      setBusy(false);
    }
  }
  async function reject(claim: ProjectClaim) {
    if (!repo?.reject || busy || rejectNote.trim().length < 5) return;
    setBusy(true);
    setError("");
    try {
      await withDeadline(repo.reject(claim.id, claim.review_version ?? 0, rejectNote));
      setClaims(await withDeadline(repo.claims()));
      setRejectNote("");
      setChecks({});
      setNotice(
        "반려 사유를 신청자에게 표시했어요. 수정 후 다시 제출할 수 있습니다.",
      );
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }
  return (
    <LocalizedContent>
      {
        <section
          className="projectReview"
          aria-labelledby="project-review-title"
        >
          <div className="reviewSectionHeading">
            <div>
              <p className="reviewEyebrow">ACCOUNT CONNECTION</p>
              <h2 id="project-review-title">프로젝트 약국 가입 검토</h2>
              <p>신청 내용을 확인하고 문의 업무 연결을 승인하세요.</p>
            </div>
            <button
              className="smallButton"
              disabled={busy || loading}
              onClick={() => setRevision(revision + 1)}
            >
              가입 신청 새로고침
            </button>
          </div>
          <div className="reviewMetrics" aria-label="계정 연결 신청 현황">
            <div>
              <span>검토 대기</span>
              <strong>
                {loading ? "—" : pending}
                <small>건</small>
              </strong>
            </div>
            <div>
              <span>승인됨</span>
              <strong>
                {loading ? "—" : claims.filter((c) => !!c.pharmacy_id).length}
                <small>건</small>
              </strong>
            </div>
            <div className="reviewMetricNote">
              <span>관리자 검토</span>
              <p>
                승인 후 선택·수신 가능
                <br />
                실제 면허 검토는 별도
              </p>
            </div>
          </div>
          {error && (
            <p className="adminAlert" role="alert">
              {error}
            </p>
          )}
          {notice && (
            <p className="reviewSuccess" role="status">
              {notice}
            </p>
          )}
          <div className="projectReviewGrid">
            <section className="reviewQueue" aria-label="계정 연결 신청 목록">
              <div className="reviewQueueHeading">
                <h3>신청 목록</h3>
                <span>{rows.length}건</span>
              </div>
              <div className="reviewFilters" aria-label="계정 연결 신청 상태">
                {(["all", "pending", "approved", "rejected"] as const).map(
                  (f) => (
                    <button
                      key={f}
                      type="button"
                      aria-pressed={filter === f}
                      onClick={() => {
                        setFilter(f);
                        setChecks({});
                      }}
                      disabled={busy}
                    >
                      {f === "all"
                        ? "전체"
                        : f === "pending"
                          ? "대기"
                          : f === "rejected"
                            ? "반려"
                            : "승인"}
                    </button>
                  ),
                )}
              </div>
              {loading ? (
                <div className="reviewEmpty" role="status">
                  <span className="reviewEmptyIcon">⋯</span>
                  <strong>신청을 확인하고 있어요</strong>
                </div>
              ) : !rows.length ? (
                <div className="reviewEmpty">
                  <span className="reviewEmptyIcon">✓</span>
                  <strong>표시할 신청이 없어요</strong>
                  <p>새 신청은 이 목록에 표시됩니다.</p>
                </div>
              ) : (
                rows.map((c) => (
                  <button
                    type="button"
                    className={`reviewQueueItem ${selected?.id === c.id ? "selected" : ""}`}
                    key={c.id}
                    aria-pressed={selected?.id === c.id}
                    onClick={() => {
                      setSelectedId(c.id);
                      setChecks({});
                    }}
                    disabled={busy}
                  >
                    <span
                      className={`reviewStatus ${c.pharmacy_id ? "approved" : ""}`}
                    >
                      {c.pharmacy_id
                        ? "승인됨"
                        : c.claim_status === "rejected"
                          ? "반려 · 수정 요청"
                          : "검토 대기"}
                    </span>
                    <strong>{c.pharmacy_name}</strong>
                    <small>{c.address || "주소 정보 없음"}</small>
                    {c.proof_complete === false && (
                      <span className="reviewStatus">자료 보완 필요</span>
                    )}
                    <span className="reviewQueueFoot">
                      신청 상세 확인 <span aria-hidden="true">↗</span>
                    </span>
                  </button>
                ))
              )}
            </section>
            <section
              className="reviewSelected"
              aria-label="계정 연결 신청 상세"
            >
              {!loading && selected ? (
                <>
                  <header>
                    <span className="reviewEyebrow">APPLICATION DETAIL</span>
                    <h3>신청 상세</h3>
                    <p>승인할 신청의 정보를 확인해 주세요.</p>
                  </header>
                  <dl className="reviewFields">
                    <div>
                      <dt>약국명</dt>
                      <dd>{selected.pharmacy_name}</dd>
                    </div>
                    <div>
                      <dt>주소</dt>
                      <dd>{selected.address || "등록된 주소 없음"}</dd>
                    </div>
                    <div>
                      <dt>신청 메모</dt>
                      <dd>{selected.note || "남긴 메모가 없어요."}</dd>
                    </div>
                    <div>
                      <dt>진행 상태</dt>
                      <dd>
                        <span
                          className={`reviewStatus ${selected.pharmacy_id ? "approved" : ""}`}
                        >
                          {selected.pharmacy_id
                            ? "프로젝트 승인 완료"
                            : selected.claim_status === "rejected"
                              ? "반려 · 수정 요청"
                              : "관리자 검토 대기"}
                        </span>
                      </dd>
                    </div>
                  </dl>
                  <div className="reviewIdentity">
                    <h4>신청자·자격 자료</h4>
                    {selected.proof_complete === false ? (
                      <p>
                        신청자 정보와 사업자·면허 증빙을 보완해야 승인할 수
                        있어요.
                      </p>
                    ) : (
                      <button
                        className="smallButton"
                        disabled={reading}
                        onClick={() => void readProof(selected.id)}
                      >
                        {reading ? "확인 중…" : "신청자·증빙정보 보기"}
                      </button>
                    )}
                    {proof && (
                      <>
                        <dl className="reviewFields">
                          <div>
                            <dt>신청자 이름</dt>
                            <dd>{proof.applicant_name}</dd>
                          </div>
                          <div>
                            <dt>계정 이메일</dt>
                            <dd>{proof.account_email}</dd>
                          </div>
                          <div>
                            <dt>연락처</dt>
                            <dd>{proof.contact_phone}</dd>
                          </div>
                          <div>
                            <dt>생년월일</dt>
                            <dd>
                              {proof.birth_date || "제공하지 않음 (선택)"}
                            </dd>
                          </div>
                          <div>
                            <dt>사업자등록번호</dt>
                            <dd>{proof.business_number}</dd>
                          </div>
                          <div>
                            <dt>약사 면허번호</dt>
                            <dd>{proof.license_number}</dd>
                          </div>
                        </dl>
                        <div className="adminActions">
                          {proof.licenseUrl && (
                            <a
                              className="smallButton"
                              href={proof.licenseUrl}
                              target="_blank"
                              rel="noreferrer"
                            >
                              면허 증빙 보기
                            </a>
                          )}
                          {proof.affiliationUrl && (
                            <a
                              className="smallButton"
                              href={proof.affiliationUrl}
                              target="_blank"
                              rel="noreferrer"
                            >
                              사업자·소속 증빙 보기
                            </a>
                          )}
                        </div>
                      </>
                    )}
                  </div>
                  <div className="reviewDecision">
                    <div
                      className="reviewActionReason"
                      id="project-approval-reason"
                      role="status"
                    >
                      {selected.claim_status === "rejected" ? (
                        <>
                          <strong>
                            신청자의 수정·재제출을 기다리고 있어요.
                          </strong>
                          <p>{selected.review_note}</p>
                        </>
                      ) : selected.proof_complete === false ? (
                        <>
                          <strong>필수 자료가 없어 승인할 수 없어요.</strong>
                          <p>
                            신청자 이름·연락처·사업자/면허번호와 면허·소속
                            증빙을 먼저 제출해 주세요. 생년월일은 선택입니다.
                          </p>
                          <a className="smallButton" href="#/pharmacy">
                            약국포털에서 신청 자료 보완
                          </a>
                          <p>해당 신청자 계정으로 로그인해 보완해야 합니다.</p>
                        </>
                      ) : !!repo.readProof && !proof ? (
                        <p>
                          먼저 ‘신청자·증빙정보 보기’를 눌러 제출 자료를 확인해
                          주세요.
                        </p>
                      ) : !selected.pharmacy_id && !checks[selected.id] ? (
                        <p>
                          자료 검토 후 아래 확인 항목에 체크하면 승인 버튼이
                          활성화됩니다.
                        </p>
                      ) : null}
                    </div>
                    <div className="reviewDecisionHeading">
                      <span aria-hidden="true">✓</span>
                      <div>
                        <strong>
                          {selected.pharmacy_id
                            ? "문의 업무가 연결되었어요"
                            : "검토 후 승인해 주세요"}
                        </strong>
                        <p>
                          프로젝트 약국 연결 승인입니다. 약사 면허 승인을
                          대신하지 않습니다.
                        </p>
                      </div>
                    </div>
                    {!selected.pharmacy_id && (
                      <label
                        className={`reviewConsent ${checks[selected.id] ? "checked" : ""}`}
                      >
                        <input
                          type="checkbox"
                          checked={!!checks[selected.id]}
                          disabled={
                            busy ||
                            selected.claim_status === "rejected" ||
                            selected.proof_complete === false ||
                            (!!repo.readProof && !proof)
                          }
                          onChange={(e) =>
                            setChecks({ [selected.id]: e.target.checked })
                          }
                        />
                        <span>
                          신청 내용을 검토했고 프로젝트 약국으로 승인합니다
                        </span>
                      </label>
                    )}
                    <button
                      aria-describedby="project-approval-reason"
                      className="button primaryButton"
                      disabled={
                        busy ||
                        loading ||
                        selected.proof_complete === false ||
                        selected.claim_status === "rejected" ||
                        (!selected.pharmacy_id && !checks[selected.id])
                      }
                      onClick={() => void connect(selected)}
                    >
                      {busy
                        ? "처리 중…"
                        : selected.pharmacy_id
                          ? "승인 상태 새로고침"
                          : "검토 완료 · 승인"}
                    </button>
                    {selected.review_note && (
                      <p className="claimReviewNote">
                        보완 요청: {selected.review_note}
                      </p>
                    )}
                    {repo.reject &&
                      !selected.pharmacy_id &&
                      selected.claim_status !== "rejected" && (
                        <details className="reviewReject">
                          <summary>반려 · 수정 요청</summary>
                          <label>
                            반려 사유
                            <textarea
                              maxLength={500}
                              value={rejectNote}
                              onChange={(e) => setRejectNote(e.target.value)}
                              placeholder="수정이 필요한 항목을 구체적으로 안내해 주세요"
                            />
                          </label>
                          <button
                            className="smallButton"
                            disabled={busy || rejectNote.trim().length < 5}
                            onClick={() => void reject(selected)}
                          >
                            사유와 함께 반려
                          </button>
                        </details>
                      )}
                  </div>
                </>
              ) : (
                <div className="reviewEmpty">
                  <span className="reviewEmptyIcon">◎</span>
                  <strong>확인할 신청을 선택하세요</strong>
                  <p>신청 정보와 승인 작업이 여기에 표시됩니다.</p>
                </div>
              )}
            </section>
          </div>
        </section>
      }
    </LocalizedContent>
  );
}
