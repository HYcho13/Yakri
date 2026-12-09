import { PharmacySetupEditor } from "../features/pharmacy/PharmacySetupEditor";
import { createPharmacySetupRepository } from "../features/pharmacy/pharmacySetupRepository";
import "./staff-workspace-page.css";
import { StaffOperationsAssistant } from "../features/help/StaffOperationsAssistant";
import {
  StaffWorkspaceHeading,
  StaffWorkspaceLoading,
} from "../components/StaffWorkspaceLoading";
import { InventoryPanel } from "../features/inventory/InventoryPanel";
import {
  createInventoryRepository,
  type InventoryRepository,
} from "../features/inventory/inventoryRepository";
import { LocalizedContent } from "../features/localization/LocalizedContent";
import { StaffEnrollmentPanel } from "../features/pharmacy/StaffEnrollmentPanel";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  createStaffWorkspaceRepository,
  type ResponseStatus,
  type StaffPharmacy,
  StaffWorkspaceAccessError,
  type StaffWorkspaceRepository,
} from "../features/pharmacy/staffWorkspaceRepository";
import type { DemoInquiry } from "../features/demo/demoRepository";
const responseChoices = [
  ["available", "원처방약 보유 응답"],
  ["consultation_possible", "동일성분 후보 약사 상담 가능"],
  ["unavailable", "보유하지 않음 응답"],
  ["checking", "확인 필요"],
] as const;

function MedicineLabel({ name }: { name: string }) {
  const separator = name.indexOf("_(");
  if (separator <= 0) return name;
  return (
    <>
      {name.slice(0, separator)}
      <span className="staffMedicineSpec">{name.slice(separator + 1)}</span>
    </>
  );
}

export function StaffWorkspacePage({
  repository,
  initialMode = "login",
  onAccessChange,
  inventoryRepository,
}: {
  repository?: StaffWorkspaceRepository;
  initialMode?: "login" | "signup";
  onAccessChange?: (allowed: boolean) => void;
  inventoryRepository?: InventoryRepository;
}) {
  const repo = useMemo(
    () => repository ?? createStaffWorkspaceRepository(),
    [repository],
  );
  const [setupRepository] = useState(createPharmacySetupRepository);
  const [setupScope, setSetupScope] = useState<string | null>(null);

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
    accountEmail = useRef<string | null | undefined>(undefined),
    acting = useRef(false);
  const sessionRequest = useRef(0);
  const headingRef = useRef<HTMLElement>(null);
  const [showInventory, setShowInventory] = useState(false);
  const [inventoryAllowed, setInventoryAllowed] = useState(false);
  const inventoryRepo = useMemo(
    () =>
      inventoryRepository ?? (repository ? null : createInventoryRepository()),
    [inventoryRepository, repository],
  );
  useEffect(() => {
    let active = true, checking = false;
    if (!allowed || !inventoryRepo) {
      setInventoryAllowed(false);
      setShowInventory(false);
      return;
    }
    const check = async () => {
      if (checking) return;
      checking = true;
      try {
        const scopes = await inventoryRepo.pharmacies();
        if (active) {
          setInventoryAllowed(scopes.length > 0);
          if (!scopes.length) setShowInventory(false);
        }
      } catch {
        if (active) {
          setInventoryAllowed(false);
          setShowInventory(false);
        }
      } finally {
        checking = false;
      }
    };
    // Initial scope is resolved with the first workspace snapshot.
    const timer = window.setInterval(() => {
      if (document.visibilityState !== "hidden") void check();
    }, 30000);
    return () => {
      active = false;
      window.clearInterval(timer);
    };
  }, [allowed, email, inventoryRepo]);
  const [chosenFilter, setFilter] = useState<
    "all" | "waiting" | "responded" | "closed"
  >();
  useEffect(() => {
    active.current = true;
    return () => {
      active.current = false;
    };
  }, []);
  const clearWorkspace = useCallback((message = "") => {
    sessionRequest.current++;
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
    const version = generation.current, request = ++sessionRequest.current;
    const current = () =>
      active.current && version === generation.current &&
      request === sessionRequest.current;
    try {
      const account = await repo.email();
      if (!current()) return;
      accountEmail.current = account;
      setEmail(account);
      if (account && repo.accountRole) {
        const role = await repo.accountRole();
        if (!current()) return;
        if (role === "admin") {
          window.location.hash = "#/admin";
          clearWorkspace();
          setLoading(true);
          return;
        }
      }
      const ok = !!account && (await repo.allowed());
      if (!current()) return;
      if (!ok) {
        clearWorkspace();
        return;
      }
      const [snapshot, canManageInventory] = await Promise.all([
        (async () => {
          const list = await repo.pharmacies();
          const choice = list.some((p) => p.pharmacy_id === selection.current)
            ? selection.current
            : list[0]?.pharmacy_id ?? "";
          const result = choice ? await repo.inquiries(choice) : [];
          return { list, choice, result };
        })(),
        inventoryRepo
          ? inventoryRepo.pharmacies().then((scopes) => scopes.length > 0)
            .catch(() => false)
          : Promise.resolve(false),
      ]);
      if (!current()) return;
      access.current = true;
      selection.current = snapshot.choice;
      setSelected(snapshot.choice);
      setPharmacies(snapshot.list);
      setRows(snapshot.result);
      setInventoryAllowed(canManageInventory);
      setAllowed(true);
      setError("");
    } catch {
      if (current()) {
        clearWorkspace("계정 권한을 확인하지 못했어요. 다시 확인해 주세요.");
      }
    } finally {
      if (current()) setLoading(false);
    }
  }, [repo, inventoryRepo, clearWorkspace]);
  useEffect(() => {
    void loadSession();
  }, [loadSession]);
  useEffect(() => {
    if (!repo) return;
    let timer: number | undefined;
    const unsubscribe = repo.watchAuth((account) => {
      if (account === accountEmail.current) return;
      const initial = accountEmail.current === undefined;
      clearWorkspace();
      accountEmail.current = account;
      setEmail(account);
      window.clearTimeout(timer);
      if (account || initial) {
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
        if (!accessChecked || caught instanceof StaffWorkspaceAccessError) {
          clearWorkspace("담당자 업무 권한과 연결을 다시 확인해 주세요.");
        } else {
          setError(
            caught instanceof Error ? caught.message : "다시 시도해 주세요.",
          );
        }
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
  const isClosed = (row: DemoInquiry) =>
    row.status !== "responded" && !needsResponse(row);
  const pending = rows.filter(needsResponse).length;
  const responded = rows.filter((row) => row.status === "responded").length;
  const closed = rows.filter(isClosed).length;
  const filter = chosenFilter === "closed" && closed === 0
    ? "all"
    : (chosenFilter ?? (pending > 0 ? "waiting" : "all"));
  const visibleRows = rows
    .filter(
      (row) =>
        filter === "all" ||
        (filter === "waiting"
          ? needsResponse(row)
          : filter === "responded"
          ? row.status === "responded"
          : isClosed(row)),
    )
    .sort(
      (a, b) =>
        Number(needsResponse(b)) - Number(needsResponse(a)) ||
        Date.parse(a.expires_at) - Date.parse(b.expires_at),
    );
  if (loading && repo) return <StaffWorkspaceLoading />;
  const inventoryAction = inventoryAllowed && (
    <button
      className={`staffWorkspaceInventoryAction ${
        showInventory ? "inventoryBackButton" : ""
      }`}
      onClick={() => {
        setShowInventory((v) => !v);
        window.requestAnimationFrame?.(() =>
          headingRef.current?.scrollIntoView?.({
            block: "start",
            behavior: window.matchMedia?.("(prefers-reduced-motion: reduce)")
                .matches
              ? "auto"
              : "smooth",
          })
        );
      }}
    >
      {showInventory ? "문의함으로 돌아가기" : "재고 관리 · 가져오기"}
    </button>
  );
  return (
    <LocalizedContent>
      {
        <main
          className={`portalPage contentWidth staffWorkspacePage staffWorkspaceReady ${
            allowed ? "staffWorkspaceActive" : ""
          } ${showInventory ? "staffInventoryPage" : ""}`}
        >
          <StaffWorkspaceHeading
            inventory={showInventory}
            headingRef={headingRef}
          />
          {!repo && <p role="alert">서버 연결 설정이 필요합니다.</p>}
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
          {allowed && showInventory && (
            <>
              {inventoryAction}
              {inventoryAllowed && inventoryRepo && (
                <InventoryPanel repository={inventoryRepo} />
              )}
            </>
          )}
          {allowed && !showInventory && (
            <div className="staffDashboard">
              <aside
                className="staffDashboardTools"
                aria-label="약국 업무 도구"
              >
                <div className="staffWorkspaceControls">
                  <label className="staffWorkspacePharmacy">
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
                    className="staffWorkspaceRefresh"
                    disabled={busy}
                    onClick={() => void refresh()}
                  >
                    문의함 새로고침
                  </button>
                </div>
                {inventoryAction}
                {selected && inventoryAllowed && setupRepository && (
                  <section className="workspaceAssistant">
                    <button
                      type="button"
                      aria-expanded={setupScope === `${email}:${selected}`}
                      onClick={() =>
                        setSetupScope((current) =>
                          current === `${email}:${selected}`
                            ? null
                            : `${email}:${selected}`
                        )}
                    >
                      약국 초기 설정
                    </button>
                    {setupScope === `${email}:${selected}` && (
                      <PharmacySetupEditor
                        key={setupScope}
                        pharmacyId={selected}
                        repository={setupRepository}
                        showGuidePublication
                      />
                    )}
                  </section>
                )}
                {selected && (
                  <StaffOperationsAssistant
                    key={`${email}:${selected}:${inventoryAllowed}`}
                    pharmacyId={selected}
                    pharmacyName={pharmacies.find((p) =>
                      p.pharmacy_id === selected
                    )?.display_name ?? selected}
                    pending={pending}
                    inquiryCount={rows.length}
                    repository={inventoryAllowed ? inventoryRepo : null}
                    onOpenWaiting={() => setFilter("waiting")}
                  />
                )}
              </aside>
              <section className="staffDashboardInbox" aria-label="약국 문의함">
                <div className="staffInboxHeading">
                  <h2>문의함</h2>
                  <small>최근 조회한 문의 기준 · 최대 50건</small>
                </div>
                <div
                  className="staffQueueFilters"
                  role="group"
                  aria-label="문의 보기"
                >
                  {(
                    [
                      ["all", "전체", rows.length],
                      ["waiting", "응답 필요", pending],
                      ["responded", "응답 완료", responded],
                      ...(closed > 0
                        ? ([["closed", "만료·취소", closed]] as const)
                        : []),
                    ] as const
                  ).map(([value, label, count]) => (
                    <button
                      type="button"
                      className="staffQueueFilter"
                      key={value}
                      aria-pressed={filter === value}
                      onClick={() => setFilter(value)}
                    >
                      {label}
                      <span className="staffFilterCount" aria-hidden="true">
                        {count}
                      </span>
                    </button>
                  ))}
                </div>
                {!rows.length && (
                  <p className="staffQueueEmpty">
                    아직 도착한 문의가 없어요. 사용자 앱에서 약국을 선택해
                    문의를 보내 주세요.
                  </p>
                )}
                {rows.length > 0 && visibleRows.length === 0 && (
                  <p className="staffQueueEmpty">
                    선택한 조건의 문의가 없어요.
                  </p>
                )}
                <div className="demoInboxList staffInquiryList">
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
                    const selectedCount = row.medicine_items.filter((_, i) =>
                      !!draft[i]
                    ).length;
                    const complete = row.medicine_items.length > 0 &&
                      selectedCount === row.medicine_items.length;
                    const cardState = enabled
                      ? "waiting"
                      : row.status === "responded"
                      ? "responded"
                      : row.status === "cancelled"
                      ? "cancelled"
                      : "expired";
                    const multiItem = row.medicine_items.length > 1;
                    return (
                      <article
                        className="demoInboxItem staffInquiryCard"
                        data-state={cardState}
                        key={row.id}
                      >
                        <header className="staffInquiryHeading">
                          <div className="staffInquiryBadges">
                            <span
                              className="staffInquiryStatus"
                              data-status={cardState}
                            >
                              {row.status === "responded"
                                ? "응답 완료"
                                : row.status === "cancelled"
                                ? "취소된 문의"
                                : enabled
                                ? "응답 대기"
                                : "만료된 문의"}
                            </span>
                            {row.medicine_items.length > 0 && (
                              <span className="staffItemCountPill">
                                {row.medicine_items.length}품목
                              </span>
                            )}
                          </div>
                          <p className="staffInquiryMeta">
                            접수{" "}
                            {new Date(row.created_at).toLocaleString("ko-KR")}
                            {enabled &&
                              ` · 문의 유효 ${
                                new Date(row.expires_at).toLocaleTimeString(
                                  "ko-KR",
                                )
                              }`}
                          </p>
                        </header>
                        {row.medicine_items.length === 0 && (
                          <h3 className="staffMedicineTitle">
                            {row.pharmacy_name}
                          </h3>
                        )}
                        {row.medicine_items.length > 0 && (
                          <div
                            className="staffMedicineList"
                            data-readonly={!enabled}
                          >
                            {row.medicine_items.map((item, i) => {
                              const savedStatus = draft[i];
                              const savedLabel = responseChoices.find((
                                [value],
                              ) => value === savedStatus)?.[1];
                              return (
                                <fieldset
                                  key={i}
                                  className="staffQuickResponse"
                                  data-readonly={!enabled}
                                  data-unanswered={enabled && !draft[i]
                                    ? "true"
                                    : undefined}
                                  disabled={!enabled || busy}
                                >
                                  <legend className="staffVisuallyHidden">
                                    {item.displayName}
                                  </legend>
                                  <div className="staffMedicineRow">
                                    <div className="staffMedicineIdentity">
                                      {multiItem && (
                                        <span
                                          className="staffMedicineIndex"
                                          aria-hidden="true"
                                        >
                                          {i + 1}
                                        </span>
                                      )}
                                      {i === 0
                                        ? (
                                          <h3 className="staffMedicineTitle">
                                            <MedicineLabel
                                              name={item.displayName}
                                            />
                                          </h3>
                                        )
                                        : (
                                          <span className="staffMedicineTitle">
                                            <MedicineLabel
                                              name={item.displayName}
                                            />
                                          </span>
                                        )}
                                    </div>
                                    {(enabled || row.status === "responded") &&
                                      (
                                        <div className="staffMedicineControl">
                                          {enabled && !draft[i] && (
                                            <span className="staffUnansweredLabel">
                                              응답 미선택
                                            </span>
                                          )}
                                          <div
                                            role="group"
                                            aria-label={`${item.displayName} 상태`}
                                          >
                                            {enabled
                                              ? responseChoices.map((
                                                [value, label],
                                              ) => (
                                                <button
                                                  type="button"
                                                  className="staffResponseChoice"
                                                  data-choice={value}
                                                  key={value}
                                                  aria-pressed={draft[i] ===
                                                    value}
                                                  disabled={!enabled || busy}
                                                  onClick={() =>
                                                    setDrafts((current) => ({
                                                      ...current,
                                                      [row.id]: {
                                                        ...current[row.id],
                                                        [i]: value,
                                                      },
                                                    }))}
                                                >
                                                  {label}
                                                </button>
                                              ))
                                              : (
                                                <span
                                                  className="staffSavedResponse"
                                                  data-response={savedStatus ??
                                                    "none"}
                                                >
                                                  {savedLabel ??
                                                    "저장된 품목 응답 없음"}
                                                </span>
                                              )}
                                          </div>
                                        </div>
                                      )}
                                  </div>
                                </fieldset>
                              );
                            })}
                          </div>
                        )}
                        <div className="staffInquiryFooter">
                          <p className="staffSelectionCount">
                            {row.status === "responded"
                              ? `저장된 응답 ${selectedCount}/${row.medicine_items.length}개 · 응답 완료`
                              : row.status === "cancelled"
                              ? "취소되어 응답할 수 없어요."
                              : !enabled
                              ? "만료되어 응답할 수 없어요."
                              : `${selectedCount}/${row.medicine_items.length}개 품목 상태 선택 · 전체 선택 후 전송`}
                          </p>
                          <details className="staffInquiryDetails">
                            <summary>문의 정보</summary>
                            <div className="staffInquiryDetailsBody">
                              <p>문의 번호: {row.id}</p>
                              {row.medicine_items.some((item) =>
                                item.displayName.includes("_(")
                              ) && (
                                <div>
                                  <p>공식 품목명</p>
                                  <ul>
                                    {row.medicine_items.map((item, i) => (
                                      <li key={i}>{item.displayName}</li>
                                    ))}
                                  </ul>
                                </div>
                              )}
                              {row.responded_at && (
                                <p>
                                  응답 시각:{" "}
                                  {new Date(row.responded_at).toLocaleString(
                                    "ko-KR",
                                  )}
                                </p>
                              )}
                            </div>
                          </details>
                        </div>
                        {enabled && (
                          <div className="staffInquiryActions">
                            {row.status === "queued" && (
                              <button
                                className="button primaryButton"
                                disabled={busy}
                                onClick={() =>
                                  void action(
                                    () => repo!.receive(row.id),
                                    "문의 수신을 확인했어요.",
                                  )}
                              >
                                문의 수신 확인
                              </button>
                            )}
                            {!complete && row.medicine_items.length > 1 && (
                              <button
                                type="button"
                                className="staffWorkspaceRefresh"
                                disabled={busy}
                                onClick={(event) =>
                                  event.currentTarget.closest("article")
                                    ?.querySelector<HTMLButtonElement>(
                                      'fieldset[data-unanswered="true"] button',
                                    )?.focus()}
                              >
                                미선택 품목으로 이동
                              </button>
                            )}
                            <button
                              className="button primaryButton"
                              disabled={!complete || busy}
                              onClick={() =>
                                void action(
                                  () =>
                                    repo!.respond(
                                      row.id,
                                      row.medicine_items.map((_, i) =>
                                        draft[i]
                                      ),
                                    ),
                                  "사용자에게 응답을 보냈어요.",
                                )}
                            >
                              사용자에게 응답 보내기
                            </button>
                          </div>
                        )}
                      </article>
                    );
                  })}
                </div>
              </section>
            </div>
          )}
          {email && (
            <button
              className={`staffWorkspaceSignOut ${
                showInventory ? "inventorySignOut" : ""
              }`}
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
                )}
            >
              로그아웃
            </button>
          )}
          <>
            {!showInventory && (
              <p className="portalPrivacyNote">
                프로젝트 운영 담당자의 수동 응답입니다. 실제 방문·조제 가능
                여부는 약국에 확인해 주세요.
              </p>
            )}
          </>
        </main>
      }
    </LocalizedContent>
  );
}
