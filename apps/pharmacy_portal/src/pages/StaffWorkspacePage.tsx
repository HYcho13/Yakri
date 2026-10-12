import { LocalizedContent } from "../features/localization/LocalizedContent";
import { StaffEnrollmentPanel } from "../features/pharmacy/StaffEnrollmentPanel";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  createStaffWorkspaceRepository,
  StaffWorkspaceAccessError,
  type ResponseStatus,
  type StaffPharmacy,
  type StaffWorkspaceRepository,
} from "../features/pharmacy/staffWorkspaceRepository";
import type { DemoInquiry } from "../features/demo/demoRepository";
export function StaffWorkspacePage({
  repository,
  initialMode = "login",
  onAccessChange,
}: {
  repository?: StaffWorkspaceRepository;
  initialMode?: "login" | "signup";
  onAccessChange?: (allowed: boolean) => void;
}) {
  const repo = useMemo(
    () => repository ?? createStaffWorkspaceRepository(),
    [repository],
  );
  const [email, setEmail] = useState<string | null>(null),
    [allowed, setAllowed] = useState(false),
    [loading, setLoading] = useState(true),
    [busy, setBusy] = useState(false),
    [error, setError] = useState(""),
    [notice, setNotice] = useState("");
  const [pharmacies, setPharmacies] = useState<StaffPharmacy[]>([]),
    [rows, setRows] = useState<DemoInquiry[]>([]),
    [selected, setSelected] = useState("");
  const [drafts, setDrafts] = useState<
    Record<string, Record<number, ResponseStatus>>
  >({});
  const selection = useRef(""),
    active = useRef(true),
    fetching = useRef(false),
    generation = useRef(0),
    access = useRef(false),
    accountEmail = useRef<string | null>(null),
    acting = useRef(false);
  const [filter, setFilter] = useState<"all" | "waiting" | "responded">("all");
  useEffect(() => {
    active.current = true;
    return () => {
      active.current = false;
    };
  }, []);
  const clearWorkspace = useCallback((message = "") => {
    generation.current++;
    access.current = false;
    acting.current = false;
    selection.current = "";
    setAllowed(false);
    setRows([]);
    setPharmacies([]);
    setSelected("");
    setDrafts({});
    setNotice("");
    setBusy(false);
    setLoading(false);
    setError(message);
  }, []);
  const refresh: () => Promise<void> = useCallback(async () => {
    if (!repo || fetching.current || !access.current || !active.current) return;
    fetching.current = true;
    const version = generation.current;
    try {
      const ok = await repo.allowed();
      if (!active.current || version !== generation.current) return;
      if (!ok) {
        clearWorkspace(
          "담당자 업무 권한이 변경됐어요. 승인 상태를 다시 확인해 주세요.",
        );
        return;
      }
      const list = await repo.pharmacies();
      if (!active.current || version !== generation.current) return;
      const choice = list.some((p) => p.pharmacy_id === selection.current)
        ? selection.current
        : (list[0]?.pharmacy_id ?? "");
      const result = choice ? await repo.inquiries(choice) : [];
      if (active.current && version === generation.current && access.current) {
        selection.current = choice;
        setSelected(choice);
        setPharmacies(list);
        setRows(result);
        setError("");
      }
    } catch (caught) {
      if (active.current && version === generation.current) {
        clearWorkspace(
          caught instanceof StaffWorkspaceAccessError
            ? caught.message
            : "업무 권한과 연결을 확인하지 못했어요. 승인 상태를 다시 확인해 주세요.",
        );
      }
    } finally {
      fetching.current = false;
      if (active.current && access.current && version !== generation.current) {
        window.setTimeout(() => void refresh(), 0);
      }
    }
  }, [repo, clearWorkspace]);
  const loadSession = useCallback(async () => {
    if (!repo) return;
    const version = generation.current;
    try {
      const account = await repo.email();
      if (!active.current || version !== generation.current) return;
      accountEmail.current = account;
      setEmail(account);
      if (account && repo.accountRole) {
        const role = await repo.accountRole();
        if (!active.current || version !== generation.current) return;
        if (role === "admin") {
          window.location.hash = "#/admin";
          clearWorkspace();
          return;
        }
      }
      const ok = !!account && (await repo.allowed());
      if (!active.current || version !== generation.current) return;
      if (!ok) {
        clearWorkspace();
        return;
      }
      access.current = true;
      setAllowed(true);
      setError("");
      await refresh();
    } catch {
      if (active.current && version === generation.current)
        clearWorkspace("계정 권한을 확인하지 못했어요. 다시 확인해 주세요.");
    } finally {
      if (active.current && version === generation.current) setLoading(false);
    }
  }, [repo, refresh, clearWorkspace]);
  useEffect(() => {
    void loadSession();
  }, [loadSession]);
  useEffect(() => {
    if (!repo) return;
    let timer: number | undefined;
    const unsubscribe = repo.watchAuth((account) => {
      if (account === accountEmail.current && account !== null) return;
      clearWorkspace();
      accountEmail.current = account;
      setEmail(account);
      window.clearTimeout(timer);
      if (account) {
        setLoading(true);
        // Run async Auth/RPC calls outside the SDK's auth event callback.
        timer = window.setTimeout(() => void loadSession(), 0);
      }
    });
    return () => {
      unsubscribe();
      window.clearTimeout(timer);
    };
  }, [repo, loadSession, clearWorkspace]);
  useEffect(() => {
    onAccessChange?.(allowed);
    return () => onAccessChange?.(false);
  }, [allowed, onAccessChange]);
  useEffect(() => {
    if (!allowed) return;
    const tick = () => {
      if (document.visibilityState !== "hidden") void refresh();
    };
    const timer = window.setInterval(tick, 5000);
    document.addEventListener("visibilitychange", tick);
    return () => {
      window.clearInterval(timer);
      document.removeEventListener("visibilitychange", tick);
    };
  }, [allowed, refresh]);
  async function action(
    work: () => Promise<void>,
    message = "",
    refreshAfter = true,
    requiresAccess = true,
  ) {
    if (acting.current || !repo || (requiresAccess && !access.current)) return;
    acting.current = true;
    setBusy(true);
    setError("");
    const version = generation.current;
    let accessChecked = !requiresAccess;
    try {
      if (requiresAccess) {
        const ok = await repo.allowed();
        if (!active.current || version !== generation.current) return;
        if (!ok) {
          clearWorkspace(
            "담당자 업무 권한이 변경됐어요. 승인 상태를 다시 확인해 주세요.",
          );
          return;
        }
        accessChecked = true;
      }
      await work();
      if (!active.current || version !== generation.current) return;
      if (message) setNotice(message);
      if (refreshAfter) await refresh();
    } catch (caught) {
      if (active.current && version === generation.current) {
        if (!accessChecked || caught instanceof StaffWorkspaceAccessError)
          clearWorkspace("담당자 업무 권한과 연결을 다시 확인해 주세요.");
        else
          setError(
            caught instanceof Error ? caught.message : "다시 시도해 주세요.",
          );
      }
    } finally {
      if (active.current && version === generation.current) {
        acting.current = false;
        setBusy(false);
      }
    }
  }
  const needsResponse = (row: DemoInquiry) =>
    (row.status === "queued" || row.status === "received") &&
    Date.parse(row.expires_at) > Date.now();
  const visibleRows = rows
    .filter(
      (row) =>
        filter === "all" ||
        (filter === "waiting"
          ? needsResponse(row)
          : row.status === "responded"),
    )
    .sort(
      (a, b) =>
        Number(needsResponse(b)) - Number(needsResponse(a)) ||
        Date.parse(a.expires_at) - Date.parse(b.expires_at),
    );
  return (
    <LocalizedContent>
      {
        <main className="portalPage contentWidth staffWorkspacePage">
          <header className="portalHeading">
            <p className="eyebrow">PHARMACY WORKSPACE</p>
            <h1>약국 업무</h1>
            <p>
              도착한 문의에 약품별로 응답해 주세요. 사용자 앱에 응답 상태가 자동
              반영됩니다.
            </p>
          </header>
          {!repo && <p role="alert">서버 연결 설정이 필요합니다.</p>}
          {loading && repo && <p role="status">계정 권한 확인 중…</p>}
          {repo && !loading && !allowed && (
            <StaffEnrollmentPanel
              key={email ?? "signed-out"}
              repo={repo}
              email={email}
              onRefresh={loadSession}
              initialMode={initialMode}
            />
          )}
          {error && <p role="alert">{error}</p>}
          {notice && <p role="status">{notice}</p>}
          {allowed && (
            <>
              <section
                className="staffQueueSummary"
                aria-label="담당자 문의 현황"
              >
                <strong>
                  응답 필요한 문의 {rows.filter(needsResponse).length}건
                </strong>
                <span>
                  접수 내용을 확인하고, 각 품목의 상태를 선택해 보내 주세요.
                </span>
              </section>
              <label>
                업무 약국
                <select
                  value={selected}
                  disabled={busy}
                  onChange={(e) => {
                    generation.current++;
                    selection.current = e.target.value;
                    setSelected(e.target.value);
                    setRows([]);
                    setDrafts({});
                    void refresh();
                  }}
                >
                  <option value="">약국 선택</option>
                  {pharmacies.map((p) => (
                    <option key={p.pharmacy_id} value={p.pharmacy_id}>
                      {p.display_name} · 대기 {p.pending_count}건
                    </option>
                  ))}
                </select>
              </label>
              <button
                className="button primaryButton"
                disabled={busy}
                onClick={() => void refresh()}
              >
                문의함 새로고침
              </button>
              <p>
                화면을 보는 동안 새 문의와 업무 권한을 주기적으로 확인합니다.
              </p>
              <div
                className="staffQueueFilters"
                role="group"
                aria-label="문의 보기"
              >
                {(
                  [
                    ["all", "전체"],
                    ["waiting", "응답 필요"],
                    ["responded", "응답 완료"],
                  ] as const
                ).map(([value, label]) => (
                  <button
                    type="button"
                    className="smallButton"
                    key={value}
                    aria-pressed={filter === value}
                    onClick={() => setFilter(value)}
                  >
                    {label}
                  </button>
                ))}
              </div>
              {!rows.length && (
                <p>
                  아직 도착한 문의가 없어요. 사용자 앱에서 약국을 선택해 문의를
                  보내 주세요.
                </p>
              )}
              {rows.length > 0 && visibleRows.length === 0 && (
                <p>선택한 조건의 문의가 없어요.</p>
              )}
              <div className="demoInboxList">
                {visibleRows.map((row) => {
                  const enabled =
                    (row.status === "queued" || row.status === "received") &&
                    Date.parse(row.expires_at) > Date.now();
                  // Completed records always show the saved response, never a local draft.
                  const draft: Record<number, ResponseStatus> =
                    row.status === "responded"
                      ? Object.fromEntries(
                          row.medicine_items.map((_, i) => [
                            i,
                            row.response_items?.[i]?.status as ResponseStatus,
                          ]),
                        )
                      : (drafts[row.id] ?? {});
                  const complete =
                    row.medicine_items.length > 0 &&
                    row.medicine_items.every((_, i) => !!draft[i]);
                  return (
                    <article className="demoInboxItem" key={row.id}>
                      <h2>{row.pharmacy_name}</h2>
                      <p>
                        {row.status === "responded"
                          ? "응답 완료"
                          : row.status === "cancelled"
                            ? "취소된 문의"
                            : enabled
                              ? "응답 대기"
                              : "만료된 문의"}
                      </p>
                      <small>문의 번호: {row.id}</small>
                      <p className="staffInquiryMeta">
                        접수 {new Date(row.created_at).toLocaleString("ko-KR")}{" "}
                        ·{" "}
                        {row.status === "responded"
                          ? "응답 기록"
                          : `문의 유효 ${new Date(row.expires_at).toLocaleTimeString("ko-KR")}`}
                      </p>
                      {row.medicine_items.map((item, i) => (
                        <fieldset
                          key={i}
                          className="staffQuickResponse"
                          disabled={!enabled || busy}
                        >
                          <legend>{item.displayName}</legend>
                          <div
                            role="group"
                            aria-label={`${item.displayName} 상태`}
                          >
                            {(
                              [
                                ["available", "확인됨"],
                                ["unavailable", "확인되지 않음"],
                                ["checking", "추가 확인 필요"],
                              ] as const
                            ).map(([value, label]) => (
                              <button
                                type="button"
                                className="staffResponseChoice"
                                key={value}
                                aria-pressed={draft[i] === value}
                                disabled={!enabled || busy}
                                onClick={() =>
                                  setDrafts((current) => ({
                                    ...current,
                                    [row.id]: {
                                      ...current[row.id],
                                      [i]: value,
                                    },
                                  }))
                                }
                              >
                                {label}
                              </button>
                            ))}
                          </div>
                        </fieldset>
                      ))}
                      <p className="staffSelectionCount">
                        {row.status === "responded"
                          ? `저장된 응답 ${row.medicine_items.filter((_, i) => !!draft[i]).length}/${row.medicine_items.length}개 · 응답 완료`
                          : `${row.medicine_items.filter((_, i) => !!draft[i]).length}/${row.medicine_items.length}개 품목 상태 선택 · 전체 선택 후 전송`}
                      </p>
                      {row.status === "queued" && enabled && (
                        <button
                          className="button primaryButton"
                          disabled={busy}
                          onClick={() =>
                            void action(
                              () => repo!.receive(row.id),
                              "문의 수신을 확인했어요.",
                            )
                          }
                        >
                          문의 수신 확인
                        </button>
                      )}
                      {enabled && (
                        <button
                          className="button primaryButton"
                          disabled={!complete || busy}
                          onClick={() =>
                            void action(
                              () =>
                                repo!.respond(
                                  row.id,
                                  row.medicine_items.map((_, i) => draft[i]),
                                ),
                              "사용자에게 응답을 보냈어요.",
                            )
                          }
                        >
                          사용자에게 응답 보내기
                        </button>
                      )}
                      {row.responded_at && (
                        <p>
                          응답 시각:{" "}
                          {new Date(row.responded_at).toLocaleString("ko-KR")}
                        </p>
                      )}
                    </article>
                  );
                })}
              </div>
            </>
          )}
          {email && (
            <button
              className="button primaryButton"
              disabled={busy}
              onClick={() =>
                void action(
                  async () => {
                    await repo!.signOut();
                    accountEmail.current = null;
                    setEmail(null);
                    clearWorkspace();
                  },
                  "",
                  false,
                  false,
                )
              }
            >
              로그아웃
            </button>
          )}
          <p className="portalPrivacyNote">
            프로젝트 운영 담당자의 수동 응답입니다. 실제 방문·조제 가능 여부는
            약국에 확인해 주세요.
          </p>
        </main>
      }
    </LocalizedContent>
  );
}
