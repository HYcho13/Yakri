import { filterInquiries, inquiryState, type InquiryFilter } from "../features/pharmacy/inquiryFilters";
import { LocalizedContent } from "../features/localization/LocalizedContent";
import { PasswordField } from "../components/forms/PasswordField";
import { ClaimApplicationPanel } from "../features/pharmacy/ClaimApplicationPanel";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { RoadLoader } from "../components/RoadLoader";
import {
  createConfiguredRepository,
  isActionable,
  PharmacyRepositoryError,
  type PharmacyRepository,
} from "../features/pharmacy/pharmacyRepository";
import {
  remainingSeconds,
  type ItemResponseDraft,
  type ItemResponseStatus,
  type PharmacyClaimRequest,
  type PharmacyClaimRequestDraft,
  type PharmacyInquiry,
  type PharmacyMembership,
  type ResponseDrafts,
} from "../features/pharmacy/types";

const choices: Array<{
  value: ItemResponseStatus;
  label: string;
  hint: string;
}> = [
  { value: "available", label: "원처방약 있음", hint: "현재 직접 확인됨" },
  {
    value: "consultation_possible",
    label: "후보 상담 가능",
    hint: "상담 참고용 후보",
  },
  { value: "unavailable", label: "없음", hint: "현재 직접 확인되지 않음" },
  { value: "checking", label: "확인 필요", hint: "추가 확인 뒤 다시 응답" },
];

export function PharmacyPortalPage({
  repository: injected,
}: {
  repository?: PharmacyRepository;
}) {
  const repository = useMemo(
    () => injected ?? createConfiguredRepository(),
    [injected],
  );
  const [memberships, setMemberships] = useState<PharmacyMembership[]>([]);
  const [pharmacyId, setPharmacyId] = useState("");
  const [inquiries, setInquiries] = useState<PharmacyInquiry[]>([]);
  const [selectedId, setSelectedId] = useState("");
  const [filter, setFilter] = useState<InquiryFilter>("all");
  const [inquiryQuery, setInquiryQuery] = useState("");
  const [drafts, setDrafts] = useState<Record<string, ResponseDrafts>>({});
  const [email, setEmail] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [signingIn, setSigningIn] = useState(false);
  const [authError, setAuthError] = useState<string | null>(null);
  const [claimRequest, setClaimRequest] = useState<PharmacyClaimRequest | null>(
    null,
  );
  const [claimSubmitting, setClaimSubmitting] = useState(false);
  const [claimError, setClaimError] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);
  const [, tick] = useState(0);
  const refreshGeneration = useRef(0);
  const active = useRef(true);
  useEffect(() => {
    active.current = true;
    return () => {
      active.current = false;
      refreshGeneration.current++;
    };
  }, []);
  const loadOwnDraft = useMemo(
    () =>
      repository?.ownClaimDraft
        ? repository.ownClaimDraft.bind(repository)
        : undefined,
    [repository],
  );
  const visibleInquiries = filterInquiries(inquiries, filter, inquiryQuery);
  const selected = visibleInquiries.find((inquiry) => inquiry.id === selectedId) ?? visibleInquiries[0] ?? null;
  const currentDrafts = selected ? (drafts[selected.id] ?? {}) : {};
  const membership = memberships.find((item) => item.pharmacyId === pharmacyId);

  const refresh = useCallback(
    async (id: string, announce = false) => {
      if (!repository || !id) return;
      const generation = ++refreshGeneration.current;
      if (announce) setRefreshing(true);
      try {
        const next = await repository.fetchInquiries(id);
        if (!active.current || generation !== refreshGeneration.current) return;
        setInquiries(next);
        setSelectedId((current) =>
          next.some((item) => item.id === current)
            ? current
            : (next[0]?.id ?? ""),
        );
        setError(null);
        if (announce) setNotice("최신 문의를 확인했어요.");
      } catch (caught) {
        if (!active.current || generation !== refreshGeneration.current) return;
        setInquiries([]);
        setSelectedId("");
        setDrafts({});
        setError(messageOf(caught));
      } finally {
        if (active.current && generation === refreshGeneration.current)
          setRefreshing(false);
      }
    },
    [repository],
  );

  const loadSession = useCallback(async () => {
    if (!repository) {
      setLoading(false);
      return;
    }
    setLoading(true);
    try {
      const nextEmail = await repository.currentUserEmail();
      setEmail(nextEmail);
      if (!nextEmail) {
        setMemberships([]);
        setPharmacyId("");
        return;
      }
      const nextMemberships = await repository.fetchMemberships();
      setMemberships(nextMemberships);
      const id = nextMemberships[0]?.pharmacyId ?? "";
      setPharmacyId(id);
      if (id) {
        await refresh(id);
      } else {
        setClaimRequest(await repository.fetchPendingClaimRequest());
      }
    } catch (caught) {
      setError(messageOf(caught));
    } finally {
      setLoading(false);
    }
  }, [refresh, repository]);

  useEffect(() => {
    void loadSession();
  }, [loadSession]);

  const signIn = async (loginEmail: string, password: string) => {
    if (!repository || signingIn) return;
    setSigningIn(true);
    setAuthError(null);
    try {
      await repository.signIn(loginEmail, password);
      await loadSession();
    } catch (caught) {
      setAuthError(messageOf(caught));
    } finally {
      setSigningIn(false);
    }
  };

  const submitClaim = async (draft: PharmacyClaimRequestDraft) => {
    if (!repository || claimSubmitting) return;
    setClaimSubmitting(true);
    setClaimError(null);
    try {
      await repository.submitClaimRequest(draft);
      setClaimRequest(await repository.fetchPendingClaimRequest());
    } catch (caught) {
      setClaimError(messageOf(caught));
    } finally {
      setClaimSubmitting(false);
    }
  };

  useEffect(() => {
    if (!repository || !selected) return;
    return repository.watchResponses(
      selected.id,
      () => void refresh(pharmacyId),
    );
  }, [pharmacyId, refresh, repository, selected]);

  useEffect(() => {
    const clock = window.setInterval(() => tick((value) => value + 1), 1_000);
    const poll = window.setInterval(() => void refresh(pharmacyId), 30_000);
    const visible = () =>
      document.visibilityState === "visible" && void refresh(pharmacyId);
    document.addEventListener("visibilitychange", visible);
    return () => {
      window.clearInterval(clock);
      window.clearInterval(poll);
      document.removeEventListener("visibilitychange", visible);
    };
  }, [pharmacyId, refresh]);

  const update = (itemId: number, draft: ItemResponseDraft) => {
    if (!selected) return;
    setNotice(null);
    setDrafts((current) => ({
      ...current,
      [selected.id]: { ...current[selected.id], [itemId]: draft },
    }));
  };

  const submit = async () => {
    if (!repository || !selected || !pharmacyId || submitting) return;
    setSubmitting(true);
    setError(null);
    setNotice(null);
    try {
      await repository.submitResponse(selected, pharmacyId, currentDrafts);
      setNotice(
        "응답을 전송했어요. 환자 화면에는 10분 동안 유효하게 표시됩니다.",
      );
      await refresh(pharmacyId);
    } catch (caught) {
      setError(messageOf(caught));
    } finally {
      setSubmitting(false);
    }
  };

  if (loading)
    return (
      <LocalizedContent>
        {<PortalState title="약국 문의함을 불러오는 중이에요" busy />}
      </LocalizedContent>
    );
  if (!repository)
    return (
      <LocalizedContent>
        {
          <PortalState
            title="Supabase 연결 설정이 필요해요"
            description="VITE_SUPABASE_URL과 VITE_SUPABASE_PUBLISHABLE_KEY를 설정해 주세요. 서비스 역할 키는 브라우저에 넣지 않습니다."
          />
        }
      </LocalizedContent>
    );
  if (!email)
    return (
      <LocalizedContent>
        {
          <PharmacyLoginForm
            submitting={signingIn}
            error={authError}
            onSubmit={signIn}
          />
        }
      </LocalizedContent>
    );
  if (memberships.length === 0) {
    return (
      <LocalizedContent>
        {
          <main className="portalPage contentWidth applicationPage">
            {claimRequest && (
              <section className="applicationStatusSummary" role="status">
                <h2>
                  {claimRequest.status === "rejected"
                    ? "신청 자료를 수정해 주세요"
                    : claimRequest.projectApproved
                      ? "약국 계정 연결 완료"
                      : "약국 계정 연결 신청을 접수했어요"}
                </h2>
                <p>
                  {claimRequest.status === "rejected"
                    ? claimRequest.reviewNote
                    : claimRequest.projectApproved
                      ? "프로젝트 약국 연결이 승인되었습니다."
                      : "관리자 검토를 기다리거나 필요한 자료를 보완해 주세요."}
                </p>
              </section>
            )}

            {(!claimRequest ||
              !claimRequest.proofComplete ||
              claimRequest.status === "rejected") && (
              <ClaimApplicationPanel
                busy={claimSubmitting}
                error={claimError}
                onSubmit={submitClaim}
                onUpload={repository.uploadClaimEvidence?.bind(repository)}
                initialName={claimRequest?.pharmacyName}
                initialAddress={claimRequest?.address}
                email={email}
                supplement={!!claimRequest}
                reviewNote={claimRequest?.reviewNote ?? ""}
                loadDraft={loadOwnDraft}
              />
            )}
          </main>
        }
      </LocalizedContent>
    );
  }

  const waiting = inquiries.filter((item) => isActionable(item)).length;
  const today = inquiries.filter(
    (item) =>
      item.respondedAt && sameDay(new Date(item.respondedAt), new Date()),
  ).length;
  const valid = inquiries.filter(
    (item) =>
      item.responseExpiresAt && Date.parse(item.responseExpiresAt) > Date.now(),
  ).length;

  return (
    <LocalizedContent>
      {
        <main className="portalPage contentWidth">
          <section className="portalTop revealSection">
            <div className="productMeta">
              <span>YAKRI PARTNER</span>
              <span>PHARMACY WORKSPACE</span>
            </div>
            <div className="productHeroBody">
              <h1>약국포털</h1>
              <p>
                품목별 상태를 직접 확인하고, 가능하면 3분 안에 응답해 주세요.
              </p>
            </div>
            <div className="storeStatus">
              <i aria-hidden="true" />
              <span>
                <strong>{membership?.pharmacyName}</strong>
                <small>{email} · 문의 수신 중</small>
              </span>
              {memberships.length > 1 && (
                <label className="pharmacySelect">
                  <span>약국 변경</span>
                  <select
                    value={pharmacyId}
                    onChange={(event) => {
                      setPharmacyId(event.target.value);
                      setSelectedId("");
                      void refresh(event.target.value, true);
                    }}
                  >
                    {memberships.map((item) => (
                      <option key={item.pharmacyId} value={item.pharmacyId}>
                        {item.pharmacyName}
                      </option>
                    ))}
                  </select>
                </label>
              )}
            </div>
            <p>
              <a className="smallButton" href="#/pharmacy-signup">
                약국 담당자 회원가입 · 등록 신청
              </a>
            </p>
            <div className="productHeroFoot">
              <span>RESPOND WITH CARE</span>
              <span>PARTNER PORTAL ↘</span>
            </div>
          </section>
          <div className="srOnly" aria-live="polite">
            {notice}
          </div>
          {error && (
            <div className="portalAlert errorAlert" role="alert">
              <span>{error}</span>
              <button
                type="button"
                onClick={() => void refresh(pharmacyId, true)}
              >
                다시 시도
              </button>
            </div>
          )}
          {notice && <div className="portalAlert successAlert">{notice}</div>}
          <section className="portalStats revealSection" aria-label="문의 현황">
            <article>
              <span>새 문의</span>
              <strong>{waiting}</strong>
              <small>응답 대기</small>
            </article>
            <article>
              <span>오늘 응답</span>
              <strong>{today}</strong>
              <small>현재 계정 기준</small>
            </article>
            <article>
              <span>유효 응답</span>
              <strong>{valid}</strong>
              <small>현재 환자에게 표시 중</small>
            </article>
          </section>
          <div className="portalLayout">
            <section
              className="inquiryListPanel panelReveal"
              aria-labelledby="inquiry-list-title"
            >
              <div className="listHeading">
                <h2 id="inquiry-list-title">문의함</h2>
                <span aria-label={`${waiting}건 대기`}>{waiting}</span>
              </div>
              <div className="listToolbar">
                <p className="panelCaption">
                  미응답·남은 시간이 짧은 순서입니다.
                </p>
                <button
                  type="button"
                  disabled={refreshing}
                  onClick={() => void refresh(pharmacyId, true)}
                >
                  {refreshing ? "확인 중…" : "새로고침"}
                </button>
              </div>
              <nav className="inquiryFilters" aria-label="문의 상태">
                {([['all', '전체'], ['waiting', '응답 대기'], ['responded', '응답 완료'], ['ended', '종료']] as const).map(([value, label]) => <button type="button" key={value} aria-pressed={filter === value} onClick={() => setFilter(value)}>{label} {inquiries.filter(item => value === 'all' || inquiryState(item) === value).length}</button>)}
              </nav>
              <label className="inquirySearch">문의 약품명 검색<input type="search" value={inquiryQuery} onChange={event => setInquiryQuery(event.target.value)} placeholder="문의에 포함된 약품명" /></label>
              <p role="status">{visibleInquiries.length}건 표시 · 전체 {inquiries.length}건</p>
              {visibleInquiries.length === 0 && inquiries.length > 0 ? <div className="compactEmpty"><strong>조건에 맞는 문의가 없어요</strong><button type="button" onClick={() => { setFilter('all'); setInquiryQuery(''); }}>검색·필터 초기화</button></div> : inquiries.length === 0 ? (
                <div className="compactEmpty">
                  <strong>도착한 문의가 없어요</strong>
                  <small>새 문의를 기다리고 있습니다.</small>
                </div>
              ) : (
                <div className="inquiryList">
                  {visibleInquiries.map((item) => (
                    <button
                      type="button"
                      className={`inquiryItem ${selectedId === item.id ? "selected" : ""}`}
                      key={item.id}
                      onClick={() => setSelectedId(item.id)}
                      aria-pressed={selectedId === item.id}
                    >
                      <span className="timer">
                        {isActionable(item) ? responseGoal(item) : "종료"}
                      </span>
                      <div>
                        <strong>
                          {item.items[0]?.displayName ?? "약품 정보 확인 중"}
                        </strong>
                        <small>
                          {item.items.length}개 품목 ·{" "}
                          {distance(item.distanceMeters)} ·{" "}
                          {relative(item.createdAt)}
                        </small>
                        <small>
                          {isActionable(item)
                            ? `문의 만료까지 ${countdown(item.expiresAt)}`
                            : "문의 종료"}
                        </small>
                      </div>
                      {item.respondedAt && <b>응답 완료 · 수정 가능</b>}
                    </button>
                  ))}
                </div>
              )}
            </section>
            {selected ? (
              <InquiryDetail
                inquiry={selected}
                drafts={currentDrafts}
                submitting={submitting}
                onUpdate={update}
                onSubmit={() => void submit()}
              />
            ) : (
              <section className="inquiryDetail detailEmpty">
                <strong>확인할 문의를 선택해 주세요</strong>
                <p>환자 개인정보와 처방전 원본은 제공되지 않습니다.</p>
              </section>
            )}
          </div>
        </main>
      }
    </LocalizedContent>
  );
}

function InquiryDetail({
  inquiry,
  drafts,
  submitting,
  onUpdate,
  onSubmit,
}: {
  inquiry: PharmacyInquiry;
  drafts: ResponseDrafts;
  submitting: boolean;
  onUpdate: (id: number, draft: ItemResponseDraft) => void;
  onSubmit: () => void;
}) {
  const active = isActionable(inquiry);
  const complete =
    inquiry.items.length > 0 && inquiry.items.every((item) => drafts[item.id]);
  const checked = inquiry.items.filter(item => drafts[item.id]).length;
  const firstUnchecked = inquiry.items.find(item => !drafts[item.id]);
  return (
    <LocalizedContent>
      {
        <section
          className="inquiryDetail detailSwap"
          aria-labelledby="inquiry-detail-title"
        >
          <div className="detailHeader">
            <div>
              <small>문의 번호 {inquiry.id.slice(0, 8).toUpperCase()}</small>
              <h2 id="inquiry-detail-title">
                품목별 상담 가능 여부를 확인해 주세요
              </h2>
            </div>
            <span className="countdown">
              {active
                ? `${responseGoal(inquiry)} · 문의 만료까지 ${countdown(inquiry.expiresAt)}`
                : "문의 종료"}
            </span>
          </div>
          <div className="privacyBanner">
            환자의 이름·전화번호·정확한 위치·처방전 원본은 제공되지 않습니다.
          </div>
          {!active && (
            <div className="portalAlert errorAlert" role="status">
              이 문의는 만료되었거나 종료되어 더 이상 응답할 수 없어요.
            </div>
          )}
          <div className="responseProgress"><strong>{checked}/{inquiry.items.length}개 품목 확인</strong><progress aria-label="품목 확인 진행률" max={Math.max(1,inquiry.items.length)} value={checked} />{active && firstUnchecked && <button type="button" className="linkButton" onClick={() => document.getElementById(`inquiry-item-${firstUnchecked.id}`)?.focus()}>미확인 품목으로 이동</button>}</div>
          <form
            onSubmit={(event) => {
              event.preventDefault();
              onSubmit();
            }}
          >
            <div className="medicineResponseList">
              {inquiry.items.map((item, index) => {
                const draft = drafts[item.id];
                return (
                  <fieldset
                    className="medicineResponseCard"
                    key={item.id}
                    id={`inquiry-item-${item.id}`} tabIndex={-1}
                    disabled={!active || submitting}
                  >
                    <legend>
                      <span>{index + 1}</span>
                      {item.displayName}
                    </legend>
                    {(item.strength || item.dosageForm) && (
                      <p>
                        {[item.strength, item.dosageForm]
                          .filter(Boolean)
                          .join(" · ")}
                      </p>
                    )}
                    <div className="itemReplyGrid">
                      {choices.map((choice) => (
                        <label
                          key={choice.value}
                          className={
                            draft?.status === choice.value ? "chosen" : ""
                          }
                        >
                          <input
                            type="radio"
                            name={`item-${item.id}`}
                            value={choice.value}
                            checked={draft?.status === choice.value}
                            onChange={() =>
                              onUpdate(item.id, { status: choice.value })
                            }
                          />
                          <span>
                            <strong>{choice.label}</strong>
                            <small>{choice.hint}</small>
                          </span>
                        </label>
                      ))}
                    </div>
                    {draft?.status === "consultation_possible" && (
                      <label className="candidateField">
                        <span>
                          상담 후보 제품명 <small>(선택)</small>
                        </span>
                        <input
                          maxLength={200}
                          value={draft.consultationCandidateDisplayName ?? ""}
                          onChange={(event) =>
                            onUpdate(item.id, {
                              ...draft,
                              consultationCandidateDisplayName:
                                event.target.value,
                            })
                          }
                          placeholder="예: 동일 성분 후보 제품명"
                        />
                        <small>
                          상담 참고용이며 대체조제 가능 확정이 아닙니다.
                        </small>
                      </label>
                    )}
                  </fieldset>
                );
              })}
            </div>
            <div className="replySubmitBar">
              <p>
                {complete
                  ? "모든 품목을 확인했습니다."
                  : `${Object.keys(drafts).length}/${inquiry.items.length}개 품목 확인`}
              </p>
              <button
                className="button primaryButton"
                type="submit"
                disabled={!active || !complete || submitting}
              >
                {submitting
                  ? "응답 전송 중…"
                  : inquiry.respondedAt
                    ? "응답 수정하기"
                    : "약국 직접 응답 보내기"}
              </button>
            </div>
          </form>
        </section>
      }
    </LocalizedContent>
  );
}

function PortalState({
  title,
  description,
  busy = false,
}: {
  title: string;
  description?: string;
  busy?: boolean;
}) {
  return (
    <LocalizedContent>
      {
        <main className="portalPage contentWidth">
          <section className="portalState" aria-live="polite" aria-busy={busy}>
            <div className="productMeta">
              <span>YAKRI PARTNER</span>
              <span>PHARMACY WORKSPACE</span>
            </div>
            <div className="portalStateCopy">
              {busy && <RoadLoader />}
              <h1>{title}</h1>
              {description && <p>{description}</p>}
            </div>
            <div className="productHeroFoot">
              <span>RESPOND WITH CARE</span>
              <span>PARTNER PORTAL ↘</span>
            </div>
          </section>
        </main>
      }
    </LocalizedContent>
  );
}

function PharmacyLoginForm({
  submitting,
  error,
  onSubmit,
}: {
  submitting: boolean;
  error: string | null;
  onSubmit: (email: string, password: string) => void;
}) {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  return (
    <LocalizedContent>
      {
        <main className="portalPage contentWidth">
          <section className="portalState" aria-live="polite">
            <div className="productMeta">
              <span>YAKRI PARTNER</span>
              <span>PHARMACY WORKSPACE</span>
            </div>
            <div className="portalStateCopy">
              <h1>약국 계정으로 로그인해 주세요</h1>
              <p>
                등록된 약국 담당자 이메일과 비밀번호로 로그인하면 문의함을
                확인할 수 있어요.
              </p>
            </div>
            <form
              className="authForm"
              onSubmit={(event) => {
                event.preventDefault();
                onSubmit(email.trim(), password);
              }}
            >
              <label>
                <span>이메일</span>
                <input
                  type="email"
                  required
                  autoComplete="username"
                  value={email}
                  onChange={(event) => setEmail(event.target.value)}
                  disabled={submitting}
                />
              </label>
              <label>
                <span>비밀번호</span>
                <PasswordField
                  required
                  autoComplete="current-password"
                  value={password}
                  onChange={(event) => setPassword(event.target.value)}
                  disabled={submitting}
                />
              </label>
              {error && (
                <div className="portalAlert errorAlert" role="alert">
                  {error}
                </div>
              )}
              <button
                className="button primaryButton"
                type="submit"
                disabled={submitting}
              >
                {submitting ? "로그인 중…" : "로그인"}
              </button>
            </form>
            <p>
              <a className="smallButton" href="#/pharmacy-signup">
                약국 담당자 회원가입 · 등록 신청
              </a>
            </p>
            <div className="productHeroFoot">
              <span>RESPOND WITH CARE</span>
              <span>PARTNER PORTAL ↘</span>
            </div>
          </section>
        </main>
      }
    </LocalizedContent>
  );
}

function countdown(value: string) {
  const seconds = remainingSeconds(value);
  return `${Math.floor(seconds / 60)
    .toString()
    .padStart(2, "0")}:${(seconds % 60).toString().padStart(2, "0")}`;
}
function responseGoal(inquiry: PharmacyInquiry) {
  if (inquiry.respondedAt) return "응답 완료";
  const deadline = new Date(
    Date.parse(inquiry.createdAt) + 3 * 60_000,
  ).toISOString();
  return remainingSeconds(deadline) > 0
    ? `3분 목표 ${countdown(deadline)}`
    : "3분 목표 지남";
}
function distance(meters: number) {
  return meters < 1_000
    ? `약 ${meters}m`
    : `약 ${(meters / 1_000).toFixed(1)}km`;
}
function relative(value: string) {
  const minutes = Math.max(
    0,
    Math.floor((Date.now() - Date.parse(value)) / 60_000),
  );
  return minutes < 1
    ? "방금"
    : minutes < 60
      ? `${minutes}분 전`
      : `${Math.floor(minutes / 60)}시간 전`;
}
function sameDay(left: Date, right: Date) {
  return (
    left.getFullYear() === right.getFullYear() &&
    left.getMonth() === right.getMonth() &&
    left.getDate() === right.getDate()
  );
}
function messageOf(error: unknown) {
  return error instanceof PharmacyRepositoryError || error instanceof Error
    ? error.message
    : "알 수 없는 오류가 발생했어요.";
}
