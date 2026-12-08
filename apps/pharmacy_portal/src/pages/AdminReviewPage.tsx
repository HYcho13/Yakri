import { AdminPharmacySetupPanel } from "../features/admin/AdminPharmacySetupPanel";
import { ConsentEvidenceReviewPanel } from "../features/admin/ConsentEvidenceReviewPanel";
import { LocalizedContent } from "../features/localization/LocalizedContent";
import { PasswordField } from "../components/forms/PasswordField";
import { withDeadline } from "../services/supabaseClient";
import { ProjectClaimsPanel } from "../features/admin/ProjectClaimsPanel";
import {
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
  type FormEvent,
} from "react";
import {
  AdminAccessError,
  createAdminReviewRepository,
  type AdminReviewRepository,
  type ReviewApplication,
  type ReviewProof,
} from "../features/admin/adminReviewRepository";
import "../styles/admin.css";
const statusLabels = {
  pending: "검토 대기",
  approved: "승인 완료",
  rejected: "보완 필요 · 반려",
  withdrawn: "권한 철회",
};
export function AdminReviewPage({
  repository,
}: {
  repository?: AdminReviewRepository;
}) {
  const repo = useMemo(
    () => repository ?? createAdminReviewRepository(),
    [repository],
  );
  const [email, setEmail] = useState<string | null>(null),
    [allowed, setAllowed] = useState(false),
    [loading, setLoading] = useState(true),
    [busy, setBusy] = useState(false),
    [error, setError] = useState(""),
    [notice, setNotice] = useState("");
  const [login, setLogin] = useState(""),
    [password, setPassword] = useState(""),
    [rows, setRows] = useState<ReviewApplication[]>([]),
    [selected, setSelected] = useState<ReviewApplication | null>(null),
    [proof, setProof] = useState<ReviewProof | null>(null),
    [filter, setFilter] = useState("pending"),
    [note, setNote] = useState(""),
    [checks, setChecks] = useState([false, false, false]);
  const generation = useRef(0),
    mounted = useRef(true),
    acting = useRef(false);
  const clear = useCallback(() => {
    setAllowed(false);
    setRows([]);
    setSelected(null);
    setProof(null);
    setChecks([false, false, false]);
    setNote("");
  }, []);
  const refresh = useCallback(async () => {
    if (!repo) return;
    const gen = ++generation.current;
    clear();
    setLoading(true);
    setError("");
    try {
      const address = await withDeadline(repo.email());
      if (!mounted.current || gen !== generation.current) return;
      setEmail(address);
      if (!address) return;
      const ok = await withDeadline(repo.allowed());
      if (!mounted.current || gen !== generation.current) return;
      setAllowed(ok);
      if (ok) {
        const list = await withDeadline(repo.list());
        if (mounted.current && gen === generation.current) setRows(list);
      }
    } catch {
      if (mounted.current && gen === generation.current) {
        clear();
        setError(
          "관리자 권한과 연결을 확인하지 못했습니다. 다시 확인해 주세요.",
        );
      }
    } finally {
      if (mounted.current && gen === generation.current) setLoading(false);
    }
  }, [repo, clear]);
  useEffect(() => {
    mounted.current = true;
    void refresh();
    const off = repo?.watchAuth(() => {
      generation.current++;
      clear();
      window.setTimeout(() => void refresh(), 0);
    });
    return () => {
      mounted.current = false;
      generation.current++;
      off?.();
    };
  }, [repo, refresh, clear]);
  useEffect(() => {
    if (!proof) return;
    const timer = window.setTimeout(() => setProof(null), 55000);
    return () => window.clearTimeout(timer);
  }, [proof]);
  async function authenticate(event: FormEvent) {
    event.preventDefault();
    if (!repo || acting.current) return;
    acting.current = true;
    setBusy(true);
    setError("");
    try {
      await repo.signIn(login, password);
      setPassword("");
      await refresh();
    } catch {
      setPassword("");
      setError("로그인하지 못했습니다. 이메일과 비밀번호를 확인해 주세요.");
    } finally {
      acting.current = false;
      if (mounted.current) setBusy(false);
    }
  }
  async function reveal() {
    if (!repo || !selected || acting.current) return;
    const id = selected.id,
      gen = generation.current;
    acting.current = true;
    setBusy(true);
    try {
      const data = await repo.proof(id);
      if (mounted.current && gen === generation.current) setProof(data);
    } catch (e) {
      if (mounted.current && gen === generation.current) {
        setProof(null);
        setError(e instanceof Error ? e.message : "증빙을 열지 못했습니다.");
        if (e instanceof AdminAccessError) clear();
      }
    } finally {
      acting.current = false;
      if (mounted.current) setBusy(false);
    }
  }
  async function patientMode() {
    if (!repo?.switchToPatient || acting.current) return;
    acting.current = true;
    setBusy(true);
    setError("");
    try {
      await repo.switchToPatient();
      if (mounted.current) {
        clear();
        window.location.hash = "#/web";
      }
    } catch {
      if (mounted.current)
        setError("권한과 연결을 확인하지 못했습니다. 다시 시도해 주세요.");
    } finally {
      acting.current = false;
      if (mounted.current) setBusy(false);
    }
  }
  async function decide(decision: "approve" | "reject" | "revoke") {
    if (!repo || !selected || acting.current) return;
    acting.current = true;
    setBusy(true);
    setError("");
    try {
      await repo.review(selected, {
        decision,
        note,
        license: checks[0],
        identity: checks[1],
        affiliation: checks[2],
      });
      if (mounted.current) {
        setNotice(
          decision === "approve"
            ? "승인했습니다. 해당 약국의 문의 응답 권한을 연결했습니다."
            : decision === "revoke"
              ? "해당 신청의 응답 권한을 철회했습니다."
              : "반려했습니다. 신청자에게 보완 안내가 표시됩니다.",
        );
        await refresh();
      }
    } catch (e) {
      if (mounted.current) {
        setError(
          e instanceof Error ? e.message : "검토를 저장하지 못했습니다.",
        );
        if (e instanceof AdminAccessError) clear();
      }
    } finally {
      acting.current = false;
      if (mounted.current) setBusy(false);
    }
  }
  return (
    <LocalizedContent>
      {
        <main className="adminPage contentWidth">
          <header className="adminHeading">
            <p className="eyebrow">YAKRI OPERATIONS</p>
            <h1>약국 가입 검토</h1>
            <p>약국 계정 연결 신청과 약사 면허·소속 신청을 검토합니다.</p>
          </header>
          {!repo ? (
            <p role="alert">관리자 서비스 연결 설정이 필요합니다.</p>
          ) : (
            <>
              {error && (
                <p className="adminAlert" role="alert">
                  {error}
                  <button
                    className="smallButton"
                    onClick={() => void refresh()}
                  >
                    다시 확인
                  </button>
                </p>
              )}
              {notice && <p role="status">{notice}</p>}
              {loading ? (
                <p role="status">로그인과 관리자 권한을 확인하고 있습니다.</p>
              ) : !email ? (
                <form className="authForm adminLogin" onSubmit={authenticate}>
                  <h2>운영자 / 관리자 로그인</h2>
                  <p>운영자가 지정한 계정만 사용할 수 있습니다.</p>
                  <label>
                    이메일
                    <input
                      type="email"
                      autoComplete="username"
                      required
                      value={login}
                      onChange={(e) => setLogin(e.target.value)}
                      disabled={busy}
                    />
                  </label>
                  <label>
                    비밀번호
                    <PasswordField
                      autoComplete="current-password"
                      required
                      value={password}
                      onChange={(e) => setPassword(e.target.value)}
                      disabled={busy}
                    />
                  </label>
                  <button className="button primaryButton" disabled={busy}>
                    {busy ? "확인 중…" : "관리자 로그인"}
                  </button>
                </form>
              ) : (
                <>
                  <div className="adminToolbar">
                    <span>{email}</span>
                    {allowed && repo.switchToPatient && (
                      <details className="adminSettings">
                        <summary>설정</summary>
                        <p>관리자 로그인은 유지됩니다.</p>
                        <button
                          className="smallButton"
                          disabled={busy}
                          onClick={() => void patientMode()}
                        >
                          일반 사용자로 전환하기
                        </button>
                      </details>
                    )}

                    <button
                      className="smallButton"
                      disabled={busy}
                      onClick={() => void refresh()}
                    >
                      새로고침
                    </button>
                    <button
                      className="smallButton"
                      disabled={busy}
                      onClick={async () => {
                        generation.current++;
                        clear();
                        try {
                          await repo.signOut();
                          setEmail(null);
                          setNotice("");
                        } catch {
                          setError(
                            "로그아웃하지 못했습니다. 다시 시도해 주세요.",
                          );
                        }
                      }}
                    >
                      로그아웃
                    </button>
                  </div>
                  {allowed && <AdminPharmacySetupPanel key={email} />}
                  {allowed && <ProjectClaimsPanel />}
                  {allowed && <ConsentEvidenceReviewPanel />}
                  {!allowed ? (
                    <section className="adminAlert">
                      <h2>관리자 권한이 없습니다</h2>
                      <p>이 계정에는 신청 검토 권한이 부여되지 않았습니다.</p>
                    </section>
                  ) : (
                    <>
                      <h2>약사 면허·소속 검토</h2>
                      <div className="adminSummary">
                        <strong>
                          {rows.filter((r) => r.status === "pending").length}건
                          검토 대기
                        </strong>
                        <span>최근 신청 최대 100건</span>
                        <label>
                          상태
                          <select
                            value={filter}
                            onChange={(e) => setFilter(e.target.value)}
                          >
                            <option value="pending">검토 대기</option>
                            <option value="approved">승인 완료</option>
                            <option value="all">전체</option>
                          </select>
                        </label>
                      </div>
                      <div className="adminGrid">
                        <section aria-label="가입 신청 목록">
                          {rows
                            .filter(
                              (r) => filter === "all" || r.status === filter,
                            )
                            .map((row) => (
                              <button
                                className={`adminRequest ${selected?.id === row.id ? "selected" : ""}`}
                                key={row.id}
                                disabled={busy}
                                onClick={() => {
                                  generation.current++;
                                  setSelected(row);
                                  setProof(null);
                                  setChecks([false, false, false]);
                                  setNote("");
                                  setError("");
                                }}
                              >
                                <span>{statusLabels[row.status]}</span>
                                <strong>{row.pharmacy_name}</strong>
                                <span>{row.address}</span>
                                <small>
                                  면허 ••••{row.credential_last4} ·{" "}
                                  {new Date(row.created_at).toLocaleDateString(
                                    "ko-KR",
                                  )}
                                </small>
                              </button>
                            ))}
                          {!rows.some(
                            (r) => filter === "all" || r.status === filter,
                          ) && <p>해당 상태의 신청이 없습니다.</p>}
                        </section>
                        <section className="adminDetail" aria-label="신청 검토">
                          {!selected ? (
                            <p>
                              신청을 선택하면 검토 정보를 확인할 수 있습니다.
                            </p>
                          ) : (
                            <>
                              <h2>{selected.pharmacy_name}</h2>
                              <p>{selected.address}</p>
                              <p>
                                사업자 확인:{" "}
                                {selected.business_verified_at
                                  ? new Date(
                                      selected.business_verified_at,
                                    ).toLocaleString("ko-KR")
                                  : "확인 자료 없음"}
                              </p>
                              <p>상태: {statusLabels[selected.status]}</p>
                              {selected.review_note && (
                                <p>최근 검토 안내: {selected.review_note}</p>
                              )}
                              <p>
                                면허·소속 증빙:{" "}
                                {selected.evidence_complete
                                  ? "첨부 완료"
                                  : "누락 · 승인 불가"}
                              </p>
                              <button
                                className="smallButton"
                                disabled={busy}
                                onClick={() => void reveal()}
                              >
                                면허 번호 · 증빙 확인
                              </button>
                              <p className="portalPrivacyNote">
                                열람 이력이 기록됩니다. 증빙 링크는 60초 동안
                                유효하며 화면의 상세 정보는 55초 후 숨겨집니다.
                              </p>
                              {proof && (
                                <div className="adminProof">
                                  <p>
                                    면허에 기재된 이름:{" "}
                                    {proof.applicant_name ?? "자료 없음"}
                                  </p>
                                  <p>제출 면허 번호: {proof.license_number}</p>
                                  <p>
                                    신청 계정:{" "}
                                    {proof.account_email ?? "기존 자료 없음"}
                                  </p>
                                  <p>
                                    연락처:{" "}
                                    {proof.contact_phone ??
                                      "기존 신청 · 자료 보완 필요"}
                                  </p>
                                  <p>
                                    생년월일 (선택):{" "}
                                    {proof.birth_date ?? "제공하지 않음"}
                                  </p>
                                  <p>
                                    사업자등록번호:{" "}
                                    {proof.business_number ?? "기존 자료 없음"}
                                  </p>
                                  {proof.licenseUrl && (
                                    <a
                                      href={proof.licenseUrl}
                                      target="_blank"
                                      rel="noreferrer"
                                    >
                                      면허 증빙 열기 ↗
                                    </a>
                                  )}
                                  {proof.affiliationUrl && (
                                    <a
                                      href={proof.affiliationUrl}
                                      target="_blank"
                                      rel="noreferrer"
                                    >
                                      약국 소속 자료 열기 ↗
                                    </a>
                                  )}
                                  <button
                                    className="smallButton"
                                    onClick={() => setProof(null)}
                                  >
                                    상세 정보 숨기기
                                  </button>
                                </div>
                              )}
                              <a
                                href="https://lic.mohw.go.kr/"
                                target="_blank"
                                rel="noreferrer"
                              >
                                보건복지부 면허 진위 확인 안내 ↗
                              </a>
                              <p>
                                자동 조회가 아닙니다. 공식 확인 결과와 본인·소속
                                대조 근거를 검토 기록에 남겨 주세요.
                              </p>
                              {[
                                "면허 증빙의 진위를 확인했습니다",
                                "신청자 본인과 면허 소유자의 일치를 확인했습니다",
                                "해당 약국의 소속을 확인했습니다",
                              ].map((label, i) => (
                                <label className="adminCheck" key={label}>
                                  <input
                                    type="checkbox"
                                    checked={checks[i]}
                                    disabled={
                                      busy || selected.status !== "pending"
                                    }
                                    onChange={(e) =>
                                      setChecks((c) =>
                                        c.map((v, j) =>
                                          j === i ? e.target.checked : v,
                                        ),
                                      )
                                    }
                                  />
                                  {label}
                                </label>
                              ))}
                              <label className="adminNote">
                                검토 결과 · 보완 안내
                                <textarea
                                  value={note}
                                  disabled={busy}
                                  minLength={5}
                                  maxLength={500}
                                  onChange={(e) => setNote(e.target.value)}
                                  placeholder="확인 방법과 결과를 적어 주세요. 주민등록번호·전체 면허번호는 적지 마세요."
                                />
                              </label>
                              <small>이 안내는 신청자에게도 표시됩니다.</small>
                              <div className="adminActions">
                                {selected.status === "pending" ? (
                                  <>
                                    <button
                                      className="button primaryButton"
                                      disabled={
                                        busy ||
                                        !selected.evidence_complete ||
                                        !selected.business_verified_at ||
                                        !checks.every(Boolean) ||
                                        note.trim().length < 5
                                      }
                                      onClick={() => void decide("approve")}
                                    >
                                      확인 완료 · 승인
                                    </button>
                                    <button
                                      className="smallButton"
                                      disabled={busy || note.trim().length < 5}
                                      onClick={() => void decide("reject")}
                                    >
                                      보완 안내 · 반려
                                    </button>
                                  </>
                                ) : selected.status === "approved" ? (
                                  <button
                                    className="smallButton"
                                    disabled={busy || note.trim().length < 5}
                                    onClick={() => void decide("revoke")}
                                  >
                                    해당 약국 응답 권한 철회
                                  </button>
                                ) : null}
                              </div>
                            </>
                          )}
                        </section>
                      </div>
                    </>
                  )}
                </>
              )}
            </>
          )}
        </main>
      }
    </LocalizedContent>
  );
}
