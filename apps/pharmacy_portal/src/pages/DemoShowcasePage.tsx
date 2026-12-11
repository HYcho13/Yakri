import { PresentationPage } from "../features/presentation/PresentationPage";
import { type ReactNode, useEffect, useMemo, useRef, useState } from "react";
import { LocalizedContent } from "../features/localization/LocalizedContent";
import { useWebsiteLanguage } from "../features/localization/websiteLanguage";
import type { ResponseStatus } from "../features/pharmacy/staffWorkspaceRepository";
import "./demo-showcase-page.css";

const flutterDemoApps = [
  { id: "patient", title: "환자 앱", href: "/app/" },
  { id: "terminal", title: "약국 단말기 앱", href: "/terminal/" },
] as const;

type FlutterDemoApp = (typeof flutterDemoApps)[number]["id"];

function DemoPhone({ children }: { children: ReactNode }) {
  return (
    <div className="demoPhoneBezel">
      <div className="demoPhoneScreen">{children}</div>
    </div>
  );
}

function FlutterDemoStage({ modeChoice, hidden }: { modeChoice: ReactNode; hidden: boolean }) {
  const { language } = useWebsiteLanguage();
  const [activeApp, setActiveApp] = useState<FlutterDemoApp>("patient");
  const [terminalOpened, setTerminalOpened] = useState(false);

  function selectApp(id: FlutterDemoApp) {
    setActiveApp(id);
    if (id === "terminal") setTerminalOpened(true);
  }

  return (
    <section aria-label="서버 연동 앱" className="demoFlutterStage" hidden={hidden}>
      <div className="demoFlutterToolbar">
        <div className="demoModeSwitch demoDeviceSwitch" role="group" aria-label="앱 화면 선택">
          {flutterDemoApps.map(({ id, title }) => (
            <button
              key={id}
              type="button"
              className="demoModeBtn"
              aria-pressed={activeApp === id}
              onClick={() => selectApp(id)}
            >
              {title}
            </button>
          ))}
        </div>
        {modeChoice}
      </div>
      {flutterDemoApps.map(({ id, title, href }) => {
        if (id === "terminal" && !terminalOpened) return null;
        const patient = id === "patient";
        const appHref = patient ? `${href}?lang=${language}` : href;
        return (
          <article
            key={id}
            className={`demoFlutterPanel demoFlutterPanel--${id}`}
            aria-label={title}
            hidden={activeApp !== id}
          >
            <header className="demoFlutterGuide">
              <h2>{patient ? "찾는 약을 약국에 문의하세요" : "도착한 문의에 응답하세요"}</h2>
              <p>
                {patient
                  ? "품목을 선택해 약국에 문의하고, 도착한 답변을 앱에서 확인하세요."
                  : "시연용 담당자 계정으로 로그인해 승인된 QA 약국의 문의를 확인하세요."}
              </p>
              {patient && (
                <ol className="demoFlutterSteps">
                  <li>약품명과 함량 확인</li>
                  <li>QA 약국에 문의 보내기</li>
                  <li>약국이 보낸 답변 확인</li>
                </ol>
              )}
              <div className="demoFlutterLinks">
                <a href={appHref} target="_blank" rel="noopener noreferrer">
                  새 탭에서 열기 <span aria-hidden="true">↗</span>
                </a>
                {!patient && <a href="#/pharmacy-workspace">약국 설정 · 재고 관리</a>}
              </div>
            </header>
            {patient ? (
              <DemoPhone>
                <iframe src={appHref} title={title} />
              </DemoPhone>
            ) : (
              <div className="demoFlutterFrame">
                <iframe src={appHref} title={title} />
              </div>
            )}
          </article>
        );
      })}
    </section>
  );
}

type DemoView = "split" | "phone" | "terminal" | "settings";

type DemoMedicine = {
  code: string;
  name: string;
  spec: string;
  ingredient: string;
  classification: "일반의약품" | "전문의약품";
};

type DemoPharmacy = {
  id: string;
  name: string;
  distanceMeters: number;
  address: string;
  phone: string;
  hours: string;
};

type DemoStockRow = {
  code: string;
  name: string;
  quantity: number;
  unit: string;
  asOfIso: string;
  stale: boolean;
};

type DemoInquiryRecord = {
  id: string;
  pharmacyId: string;
  pharmacyName: string;
  distanceMeters: number;
  items: DemoMedicine[];
  status: "queued" | "received" | "responded" | "expired";
  createdAt: string;
  respondedAt?: string;
  expiresAt: string;
  responses: Partial<Record<number, ResponseStatus>>;
};

const CATALOG: DemoMedicine[] = [
  {
    code: "646901120",
    name: "타이레놀8시간이알서방정(아세트아미노펜)",
    spec: "(0.65g/1정)",
    ingredient: "아세트아미노펜",
    classification: "일반의약품",
  },
  {
    code: "646900410",
    name: "어린이타이레놀현탁액(아세트아미노펜(미분화))",
    spec: "(16g/500mL)(무색소)",
    ingredient: "아세트아미노펜",
    classification: "일반의약품",
  },
  {
    code: "641100520",
    name: "아스피린프로텍트정100밀리그램",
    spec: "(0.1g/1정)",
    ingredient: "아스피린",
    classification: "일반의약품",
  },
  {
    code: "652100880",
    name: "록소프로펜나트륨정60밀리그램",
    spec: "(60mg/1정)",
    ingredient: "록소프로펜나트륨수화물",
    classification: "전문의약품",
  },
];

const INITIAL_PHARMACIES: DemoPharmacy[] = [
  {
    id: "qa-ph-1",
    name: "약리 시연 온누리약국",
    distanceMeters: 210,
    address: "서울특별시 종로구 사직로 120",
    phone: "02-0000-1010",
    hours: "월~금 09:00–19:30 · 토 09:00–14:00",
  },
  {
    id: "qa-ph-2",
    name: "약리 시연 건강약국",
    distanceMeters: 480,
    address: "서울특별시 종로구 새문안로 88",
    phone: "02-0000-2020",
    hours: "매일 09:00–21:00",
  },
  {
    id: "qa-ph-3",
    name: "약리 시연 바른약국",
    distanceMeters: 860,
    address: "서울특별시 중구 세종대로 110",
    phone: "02-0000-3030",
    hours: "월~토 08:30–19:00",
  },
];

const RESPONSE_CHOICES: readonly [ResponseStatus, string, string][] = [
  ["available", "원처방약 보유 응답", "1"],
  ["consultation_possible", "동일성분 후보 약사 상담 가능", "2"],
  ["unavailable", "보유하지 않음 응답", "3"],
  ["checking", "확인 필요", "4"],
];

const SAMPLE_CSV = [
  "약품코드,약품명,재고수량,단위,재고기준시각",
  `646901120,타이레놀8시간이알서방정(아세트아미노펜),24,정,${new Date().toISOString()}`,
  `646900410,어린이타이레놀현탁액(아세트아미노펜(미분화)),0,병,${new Date().toISOString()}`,
  `641100520,아스피린프로텍트정100밀리그램,18,정,${new Date(Date.now() - 8 * 3600_000).toISOString()}`,
  `652100880,록소프로펜나트륨정60밀리그램,12,정,${new Date().toISOString()}`,
].join("\n");

function formatTime(iso: string) {
  return new Date(iso).toLocaleTimeString("ko-KR", {
    hour: "2-digit",
    minute: "2-digit",
    second: "2-digit",
  });
}

function makeSeedStock(): DemoStockRow[] {
  const freshIso = new Date(Date.now() - 25 * 60_000).toISOString();
  const staleIso = new Date(Date.now() - 9 * 3600_000).toISOString();
  return [
    {
      code: "646901120",
      name: "타이레놀8시간이알서방정(아세트아미노펜)",
      quantity: 14,
      unit: "정",
      asOfIso: freshIso,
      stale: false,
    },
    {
      code: "646900410",
      name: "어린이타이레놀현탁액(아세트아미노펜(미분화))",
      quantity: 0,
      unit: "병",
      asOfIso: freshIso,
      stale: false,
    },
    {
      code: "641100520",
      name: "아스피린프로텍트정100밀리그램",
      quantity: 8,
      unit: "정",
      asOfIso: staleIso,
      stale: true,
    },
  ];
}

function makeSeedInquiries(): DemoInquiryRecord[] {
  const now = Date.now();
  return [
    {
      id: "demo-inq-1001",
      pharmacyId: "qa-ph-1",
      pharmacyName: "약리 시연 온누리약국",
      distanceMeters: 210,
      items: [CATALOG[0], CATALOG[1]],
      status: "queued",
      createdAt: new Date(now - 90_000).toISOString(),
      expiresAt: new Date(now + 8.5 * 60_000).toISOString(),
      responses: {},
    },
  ];
}

function parseDemoCsv(text: string): {
  rows: DemoStockRow[];
  errors: string[];
} {
  const lines = text
    .replace(/^\uFEFF/, "")
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter(Boolean);
  if (lines.length < 2) {
    return { rows: [], errors: ["헤더와 1개 이상의 재고 행이 필요합니다."] };
  }
  const header = lines[0].split(",").map((c) => c.trim());
  const expected = ["약품코드", "약품명", "재고수량", "단위", "재고기준시각"];
  if (
    header.length !== 5 ||
    expected.some((col, idx) => header[idx] !== col)
  ) {
    return {
      rows: [],
      errors: [
        "5개 정규 열(약품코드,약품명,재고수량,단위,재고기준시각)만 허용됩니다. 개인정보 열은 제외해 주세요.",
      ],
    };
  }
  const rows: DemoStockRow[] = [];
  const errors: string[] = [];
  const seen = new Set<string>();
  lines.slice(1).forEach((line, idx) => {
    const rowNum = idx + 2;
    const cols = line.split(",").map((c) => c.trim());
    if (cols.length !== 5) {
      errors.push(`${rowNum}행: 5개 열 형식이 아닙니다.`);
      return;
    }
    const [code, name, qtyRaw, unit, asOfRaw] = cols;
    if (seen.has(code)) {
      errors.push(`${rowNum}행: 중복된 약품코드(${code})입니다.`);
      return;
    }
    seen.add(code);
    const official = CATALOG.find((m) => m.code === code);
    if (!official || official.name !== name) {
      errors.push(
        `${rowNum}행: 공식 기준정보 코드·제품명과 일치하지 않습니다.`,
      );
      return;
    }
    if (!/^\d+$/.test(qtyRaw)) {
      errors.push(`${rowNum}행: 수량은 0 이상의 정수만 허용됩니다.`);
      return;
    }
    const parsedTime = Date.parse(asOfRaw);
    if (Number.isNaN(parsedTime) || !/(Z|[+-]\d{2}:\d{2})$/.test(asOfRaw)) {
      errors.push(`${rowNum}행: 시간대가 포함된 ISO-8601 기준시각이 필요합니다.`);
      return;
    }
    if (parsedTime > Date.now() + 5 * 60_000) {
      errors.push(`${rowNum}행: 미래 기준시각은 반영할 수 없습니다.`);
      return;
    }
    rows.push({
      code,
      name,
      quantity: Number(qtyRaw),
      unit,
      asOfIso: new Date(parsedTime).toISOString(),
      stale: Date.now() - parsedTime > 6 * 3600_000,
    });
  });
  return { rows, errors };
}

function evaluateShadowTrial(
  inquiry: DemoInquiryRecord,
  stock: DemoStockRow[],
  threshold: number,
): { label: string; detail: string; tone: "ok" | "warn" | "neutral" } {
  if (inquiry.items.length > 5) {
    return {
      label: "추가 확인 필요 (5품목 초과)",
      detail: "6품목 이상은 자동 비교 대상에서 제외합니다.",
      tone: "warn",
    };
  }
  const matched = inquiry.items.map((item) =>
    stock.find((s) => s.code === item.code && s.name === item.name)
  );
  if (matched.some((m) => !m)) {
    return {
      label: "추가 확인 필요 (기록 없음)",
      detail: "승인 CSV에 일치하는 품목 기록이 없어 약사 직접 확인이 필요합니다.",
      tone: "warn",
    };
  }
  if (matched.some((m) => m!.stale)) {
    return {
      label: "추가 확인 필요 (6시간 초과)",
      detail: "기준시각이 6시간을 지난 기록이 포함되어 자동 판단을 보류합니다.",
      tone: "warn",
    };
  }
  if (matched.every((m) => m!.quantity >= threshold)) {
    return {
      label: `참고 판정: 전 품목 기준(${threshold}) 이상`,
      detail: "단말기 내부 참고용이며 환자 응답·실제 재고를 자동 확정하지 않습니다.",
      tone: "ok",
    };
  }
  if (matched.every((m) => m!.quantity === 0)) {
    return {
      label: "참고 판정: 전 품목 기록 수량 0",
      detail: "기록 수량 0은 현재 품절 보증이 아니므로 약사가 직접 확인해 응답합니다.",
      tone: "neutral",
    };
  }
  return {
    label: "추가 확인 필요 (혼합·경계 수량)",
    detail: "품목별 수량이 기준치 미만이거나 혼합되어 약사 직접 확인이 필요합니다.",
    tone: "warn",
  };
}

export function DemoShowcasePage() {
  if (import.meta.env.MODE !== "test" && import.meta.env.VITE_YAKRI_FULL_SHOWCASE !== "false") return <PresentationPage />;
  return <LegacyDemoShowcasePage />;
}

function LegacyDemoShowcasePage() {
  const hasFlutterApps = import.meta.env.VITE_YAKRI_FLUTTER_PREVIEWS === "true";
  const [liveMode, setLiveMode] = useState(hasFlutterApps);
  const [syntheticOpened, setSyntheticOpened] = useState(false);
  const [modeChanged, setModeChanged] = useState(false);
  const [presenting, setPresenting] = useState(false);
  const stageRef = useRef<HTMLElement>(null);
  const presentationButton = useRef<HTMLButtonElement>(null);
  const changingDisplay = useRef(false);

  useEffect(() => {
    if (!presenting) return;
    const stage = stageRef.current;
    let usedBrowserFullscreen = document.fullscreenElement === stage;

    function closePresentation() {
      setPresenting(false);
      presentationButton.current?.focus({ preventScroll: true });
    }

    function syncFullscreen() {
      if (document.fullscreenElement === stage) {
        usedBrowserFullscreen = true;
      } else if (usedBrowserFullscreen) {
        closePresentation();
      }
    }

    function handleEscape(event: KeyboardEvent) {
      if (event.key === "Escape" && !document.fullscreenElement) {
        closePresentation();
      }
    }

    document.addEventListener("fullscreenchange", syncFullscreen);
    document.addEventListener("keydown", handleEscape);
    return () => {
      document.removeEventListener("fullscreenchange", syncFullscreen);
      document.removeEventListener("keydown", handleEscape);
    };
  }, [presenting]);

  async function togglePresentation() {
    const stage = stageRef.current;
    if (!stage || changingDisplay.current) return;
    changingDisplay.current = true;
    try {
      if (presenting) {
        if (document.fullscreenElement === stage) await document.exitFullscreen();
        setPresenting(false);
      } else {
        setPresenting(true);
        await stage.requestFullscreen?.();
      }
    } catch {
      // The page-level presentation remains available when fullscreen is denied.
    } finally {
      changingDisplay.current = false;
    }
  }


  function chooseMode(next: boolean) {
    if (next === liveMode) return;
    setModeChanged(true);
    if (!next) setSyntheticOpened(true);
    setLiveMode(next);
  }
  const [view, setView] = useState<DemoView>("split");

  // Shared live browser state across Phone <-> Terminal <-> Pharmacy Settings
  const [pharmacies, setPharmacies] = useState<DemoPharmacy[]>(
    INITIAL_PHARMACIES,
  );
  const [stock, setStock] = useState<DemoStockRow[]>(makeSeedStock);
  const [inquiries, setInquiries] = useState<DemoInquiryRecord[]>(
    makeSeedInquiries,
  );
  const [shadowEnabled, setShadowEnabled] = useState(false);
  const [shadowThreshold, setShadowThreshold] = useState(3);

  // Patient Phone UI state
  const [phoneStep, setPhoneStep] = useState<"search" | "inbox">("search");
  const [searchTerm, setSearchTerm] = useState("");
  const [selectedCodes, setSelectedCodes] = useState<string[]>([
    CATALOG[0].code,
  ]);
  const [radiusKm, setRadiusKm] = useState<1 | 2 | 3>(1);
  const [targetPharmacyId, setTargetPharmacyId] = useState<string>("qa-ph-1");
  const [phoneNotice, setPhoneNotice] = useState("");

  // Pharmacist Terminal UI state
  const [activeInquiryId, setActiveInquiryId] = useState<string>(
    "demo-inq-1001",
  );
  const [terminalDrafts, setTerminalDrafts] = useState<
    Record<string, Partial<Record<number, ResponseStatus>>>
  >({});
  const [terminalNotice, setTerminalNotice] = useState("");

  // Pharmacy Settings UI state
  const activePharmacy = pharmacies[0];
  const [setupVersion, setSetupVersion] = useState(1);
  const [setupPaste, setSetupPaste] = useState("");
  const [setupAddress, setSetupAddress] = useState(activePharmacy.address);
  const [setupPhone, setSetupPhone] = useState(activePharmacy.phone);
  const [setupHours, setSetupHours] = useState(activePharmacy.hours);
  const [setupSource, setSetupSource] = useState<"csv" | "pending">("csv");
  const [setupStatus, setSetupStatus] = useState("");
  const [csvInput, setCsvInput] = useState(SAMPLE_CSV);
  const [csvPreview, setCsvPreview] = useState<{
    rows: DemoStockRow[];
    errors: string[];
  } | null>(null);
  const [csvConfirmed, setCsvConfirmed] = useState(false);
  const [csvNotice, setCsvNotice] = useState("");

  const filteredCatalog = useMemo(() => {
    const q = searchTerm.trim().toLowerCase();
    if (!q) return CATALOG;
    return CATALOG.filter(
      (m) =>
        m.name.toLowerCase().includes(q) ||
        m.ingredient.toLowerCase().includes(q) ||
        m.code.includes(q),
    );
  }, [searchTerm]);

  const nearbyPharmacies = useMemo(
    () =>
      [...pharmacies]
        .filter((p) => p.distanceMeters <= radiusKm * 1000)
        .sort(
          (a, b) =>
            a.distanceMeters - b.distanceMeters ||
            a.name.localeCompare(b.name, "ko"),
        ),
    [pharmacies, radiusKm],
  );

  const selectedInquiry = useMemo(
    () =>
      inquiries.find((inq) => inq.id === activeInquiryId) ??
      inquiries[0] ??
      null,
    [inquiries, activeInquiryId],
  );

  const waitingCount = useMemo(
    () =>
      inquiries.filter(
        (inq) => inq.status === "queued" || inq.status === "received",
      ).length,
    [inquiries],
  );

  const activeDraft = selectedInquiry
    ? (selectedInquiry.status === "responded"
      ? selectedInquiry.responses
      : (terminalDrafts[selectedInquiry.id] ?? {}))
    : {};

  const canSendTerminalResponse = Boolean(
    selectedInquiry &&
      (selectedInquiry.status === "queued" ||
        selectedInquiry.status === "received") &&
      selectedInquiry.items.length > 0 &&
      selectedInquiry.items.every((_, idx) => Boolean(activeDraft[idx])),
  );

  // Keyboard shortcuts 1/2/3/4 on pharmacist terminal (assigns next unanswered item, never auto-sends)
  useEffect(() => {
    if (liveMode || (view !== "split" && view !== "terminal")) return;
    const onKeyDown = (event: KeyboardEvent) => {
      if (
        event.target instanceof HTMLInputElement ||
        event.target instanceof HTMLTextAreaElement ||
        event.target instanceof HTMLSelectElement
      ) {
        return;
      }
      const match = RESPONSE_CHOICES.find(([, , key]) => key === event.key);
      if (
        !match ||
        !selectedInquiry ||
        (selectedInquiry.status !== "queued" &&
          selectedInquiry.status !== "received")
      ) {
        return;
      }
      const current = terminalDrafts[selectedInquiry.id] ?? {};
      const nextIdx = selectedInquiry.items.findIndex((_, idx) => !current[idx]);
      const targetIdx = nextIdx >= 0 ? nextIdx : 0;
      setTerminalDrafts((prev) => ({
        ...prev,
        [selectedInquiry.id]: {
          ...prev[selectedInquiry.id],
          [targetIdx]: match[0],
        },
      }));
      setTerminalNotice(
        `단축키 ${match[2]}: ${targetIdx + 1}번 품목에 '${match[1]}'을 선택했어요. 전송 버튼을 눌러 완료하세요.`,
      );
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [liveMode, view, selectedInquiry, terminalDrafts]);

  function toggleMedicine(code: string) {
    setSelectedCodes((prev) =>
      prev.includes(code)
        ? prev.filter((c) => c !== code)
        : prev.length >= 5
        ? prev
        : [...prev, code]
    );
  }

  function sendPatientInquiry() {
    const chosen = CATALOG.filter((m) => selectedCodes.includes(m.code));
    const pharmacy = nearbyPharmacies.find((p) => p.id === targetPharmacyId) ??
      nearbyPharmacies[0];
    if (!chosen.length || !pharmacy) return;
    const now = Date.now();
    const id = `demo-inq-${String(now).slice(-4)}`;
    const record: DemoInquiryRecord = {
      id,
      pharmacyId: pharmacy.id,
      pharmacyName: pharmacy.name,
      distanceMeters: pharmacy.distanceMeters,
      items: chosen,
      status: "queued",
      createdAt: new Date(now).toISOString(),
      expiresAt: new Date(now + 10 * 60_000).toISOString(),
      responses: {},
    };
    setInquiries((prev) => [record, ...prev]);
    setActiveInquiryId(id);
    setPhoneStep("inbox");
    setPhoneNotice(
      `${pharmacy.name}에 ${chosen.length}품목 익명 문의를 보냈어요. 약사 단말기에 즉시 도착했습니다.`,
    );
    setTerminalNotice(`새 익명 문의(${id})가 도착했습니다.`);
  }

  function receiveInquiry(id: string) {
    setInquiries((prev) =>
      prev.map((inq) =>
        inq.id === id && inq.status === "queued"
          ? { ...inq, status: "received" }
          : inq
      )
    );
    setTerminalNotice("문의 수신을 확인했어요. 품목별 상태를 선택해 주세요.");
  }

  function submitTerminalResponse() {
    if (!selectedInquiry || !canSendTerminalResponse) return;
    const draft = terminalDrafts[selectedInquiry.id] ?? {};
    const now = Date.now();
    setInquiries((prev) =>
      prev.map((inq) =>
        inq.id === selectedInquiry.id
          ? {
            ...inq,
            status: "responded",
            respondedAt: new Date(now).toISOString(),
            expiresAt: new Date(now + 10 * 60_000).toISOString(),
            responses: { ...draft },
          }
          : inq
      )
    );
    setTerminalNotice(
      `${selectedInquiry.id}의 품목별 수동 응답을 전송했어요. 환자 핸드폰에 반영됩니다.`,
    );
    setPhoneNotice(
      `${selectedInquiry.pharmacyName}의 약국 직접 응답이 도착했어요. 방문 전 전화 재확인 후 방문해 주세요.`,
    );
  }

  function simulateExpiry(id: string) {
    setInquiries((prev) =>
      prev.map((inq) =>
        inq.id === id
          ? {
            ...inq,
            status: "expired",
            expiresAt: new Date(Date.now() - 60_000).toISOString(),
          }
          : inq
      )
    );
    setPhoneNotice("응답 유효시간(10분)이 지나 '재확인 필요'로 전환됐어요.");
  }

  function resetDemo() {
    const seed = makeSeedInquiries();
    setPharmacies(INITIAL_PHARMACIES);
    setStock(makeSeedStock());
    setInquiries(seed);
    setActiveInquiryId(seed[0].id);
    setTerminalDrafts({});
    setShadowEnabled(false);
    setPhoneStep("search");
    setSelectedCodes([CATALOG[0].code]);
    setPhoneNotice("");
    setTerminalNotice("시연 상태를 초기 샘플로 되돌렸어요.");
    setCsvPreview(null);
    setCsvConfirmed(false);
    setCsvNotice("");
    setSetupStatus("");
  }

  function parseSetupPaste() {
    const lines = setupPaste.split(/\r?\n/);
    let updated = false;
    for (const raw of lines) {
      const idx = raw.indexOf(":");
      if (idx < 0) continue;
      const key = raw.slice(0, idx).trim();
      const val = raw.slice(idx + 1).trim();
      if (!val) continue;
      if (key.includes("주소")) {
        setSetupAddress(val);
        updated = true;
      } else if (key.includes("전화")) {
        setSetupPhone(val);
        updated = true;
      } else if (key.includes("영업") || key.includes("시간")) {
        setSetupHours(val);
        updated = true;
      } else if (key.includes("재고")) {
        setSetupSource(val.toLowerCase().includes("csv") ? "csv" : "pending");
        updated = true;
      }
    }
    setSetupPaste("");
    setSetupStatus(
      updated
        ? "붙여넣은 내용으로 초안 필드를 채웠어요. 확인 후 저장을 눌러 주세요."
        : "인식된 항목이 없어요. '주소: ... / 영업시간: ...' 형식으로 붙여넣어 주세요.",
    );
  }

  function savePharmacySetup() {
    setPharmacies((prev) =>
      prev.map((p, idx) =>
        idx === 0
          ? {
            ...p,
            address: setupAddress.trim() || p.address,
            phone: setupPhone.trim() || p.phone,
            hours: setupHours.trim() || p.hours,
          }
          : p
      )
    );
    setSetupVersion((v) => v + 1);
    setSetupStatus(
      `약국 초기 설정 공동 초안(v${setupVersion + 1})을 저장했어요. (시연 메모리 반영 · 공개 디렉터리 및 자동 회신 미변경)`,
    );
  }

  function runCsvPreview() {
    const result = parseDemoCsv(csvInput);
    setCsvPreview(result);
    setCsvConfirmed(false);
    setCsvNotice(
      result.errors.length > 0
        ? `검증 오류 ${result.errors.length}건이 있어 반영할 수 없어요.`
        : `${result.rows.length}품목 검증을 통과했어요. 확인 체크 후 '확정 반영'을 눌러 주세요.`,
    );
  }

  function commitCsvStock() {
    if (!csvPreview || csvPreview.errors.length > 0 || !csvConfirmed) return;
    setStock((prev) => {
      const map = new Map(prev.map((r) => [r.code, r]));
      for (const row of csvPreview.rows) {
        map.set(row.code, row);
      }
      return Array.from(map.values());
    });
    setCsvNotice(
      `${csvPreview.rows.length}품목의 CSV 재고 스냅샷을 단말기 참고 재고에 반영했어요. (누락 품목 0 덮어쓰기 없음 · 환자 자동 회신 안 함)`,
    );
    setCsvPreview(null);
    setCsvConfirmed(false);
  }

  const renderPhonePanel = () => (
    <section
      className="demoDevicePhone"
      aria-label="환자용 핸드폰 시연 화면"
    >
      <DemoPhone>
        <div className="demoPhoneHeader">
          <div>
            <span className="demoRoleTag">환자 앱 시연</span>
            <h2>약리</h2>
          </div>
          <div className="demoPhoneTabs" role="tablist" aria-label="환자 화면 전환">
            <button
              type="button"
              role="tab"
              aria-selected={phoneStep === "search"}
              onClick={() => setPhoneStep("search")}
            >
              약품 문의
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={phoneStep === "inbox"}
              onClick={() => setPhoneStep("inbox")}
            >
              내 문의 ({inquiries.length})
            </button>
          </div>
        </div>

        <div className="demoPhoneBody">
          {phoneNotice && (
            <p className="demoInlineNotice" role="status">
              {phoneNotice}
            </p>
          )}

          {phoneStep === "search" && (
            <>
              <div className="demoPhoneCard">
                <h3>1. 공식 기준정보 의약품 선택</h3>
                <p className="demoCaption">
                  처방전·약봉투 인식 후보나 검색어는 공식 제품명·함량·제형을
                  직접 확인해 선택합니다. (최대 5품목)
                </p>
                <label className="demoFieldLabel">
                  약품명·성분 검색
                  <input
                    type="search"
                    value={searchTerm}
                    onChange={(e) => setSearchTerm(e.target.value)}
                    placeholder="예: 타이레놀, 아스피린"
                  />
                </label>
                <ul className="demoMedicinePickList">
                  {filteredCatalog.map((med) => {
                    const checked = selectedCodes.includes(med.code);
                    return (
                      <li key={med.code}>
                        <button
                          type="button"
                          className="demoMedicinePickBtn"
                          aria-pressed={checked}
                          onClick={() => toggleMedicine(med.code)}
                        >
                          <span className="demoPickCheck" aria-hidden="true">
                            {checked ? "✓" : "+"}
                          </span>
                          <span className="demoPickInfo">
                            <strong>{med.name}</strong>
                            <small>
                              {med.spec} · {med.classification} · 코드 {med.code}
                            </small>
                          </span>
                        </button>
                      </li>
                    );
                  })}
                </ul>
                <a
                  className="demoOfficialLink"
                  href="https://nedrug.mfds.go.kr/searchDrug"
                  target="_blank"
                  rel="noreferrer"
                >
                  식약처 의약품안전나라에서 공식 정보 확인 ↗
                </a>
              </div>

              <div className="demoPhoneCard">
                <h3>2. 반경 및 참여 약국 선택 (거리순)</h3>
                <div className="demoRadiusRow" role="group" aria-label="탐색 반경">
                  {([1, 2, 3] as const).map((km) => (
                    <button
                      key={km}
                      type="button"
                      className="demoChipBtn"
                      aria-pressed={radiusKm === km}
                      onClick={() => setRadiusKm(km)}
                    >
                      {km}km
                    </button>
                  ))}
                </div>
                <div className="demoPharmacyList">
                  {nearbyPharmacies.map((ph) => (
                    <button
                      key={ph.id}
                      type="button"
                      className="demoPharmacyOption"
                      aria-pressed={targetPharmacyId === ph.id}
                      onClick={() => setTargetPharmacyId(ph.id)}
                    >
                      <div>
                        <strong>{ph.name}</strong>
                        <small>{ph.address}</small>
                        <small>{ph.hours}</small>
                      </div>
                      <span className="demoDistanceTag">
                        {ph.distanceMeters}m
                      </span>
                    </button>
                  ))}
                </div>
                <p className="demoPrivacyFoot">
                  약국에는 선택한 공식 약품 정보만 익명 전달됩니다. 이름·연락처·처방전
                  원본·정확한 좌표는 전송하지 않아요.
                </p>
                <button
                  type="button"
                  className="button primaryButton demoFullBtn"
                  disabled={selectedCodes.length === 0}
                  onClick={sendPatientInquiry}
                >
                  선택한 {selectedCodes.length}품목으로 약국에 문의 보내기
                </button>
              </div>
            </>
          )}

          {phoneStep === "inbox" && (
            <div className="demoPhoneInbox">
              {inquiries.map((inq) => (
                <article className="demoPhoneCard" key={inq.id}>
                  <div className="demoPhoneInqHead">
                    <div>
                      <strong>{inq.pharmacyName}</strong>
                      <small>
                        거리순 {inq.distanceMeters}m · 접수 {formatTime(inq.createdAt)}
                      </small>
                    </div>
                    <span
                      className="demoStatusBadge"
                      data-status={inq.status}
                    >
                      {inq.status === "responded"
                        ? "약국 직접 응답"
                        : inq.status === "expired"
                        ? "응답 만료 · 재확인 필요"
                        : "응답 대기"}
                    </span>
                  </div>
                  <ul className="demoPhoneInqItems">
                    {inq.items.map((item, idx) => {
                      const st = inq.responses[idx];
                      const label = RESPONSE_CHOICES.find(
                        ([v]) => v === st,
                      )?.[1];
                      return (
                        <li key={item.code}>
                          <span>
                            {item.name}
                            <small>{item.spec}</small>
                          </span>
                          {inq.status === "responded" && label && (
                            <span
                              className="demoRespPill"
                              data-response={st}
                            >
                              {label}
                            </span>
                          )}
                          {inq.status === "expired" && (
                            <span
                              className="demoRespPill"
                              data-response="checking"
                            >
                              재확인 필요
                            </span>
                          )}
                        </li>
                      );
                    })}
                  </ul>
                  {inq.status === "responded" && inq.respondedAt && (
                    <div className="demoPhoneInqMeta">
                      <p>
                        응답 시각 {formatTime(inq.respondedAt)} · 유효 시각{" "}
                        {formatTime(inq.expiresAt)} (10분 유효)
                      </p>
                      <p>
                        방문 전 약국(
                        {pharmacies.find((p) => p.id === inq.pharmacyId)?.phone ??
                          activePharmacy.phone}
                        )에 전화로 다시 확인한 뒤 처방전 원본을 지참해 방문해
                        주세요.
                      </p>
                      <button
                        type="button"
                        className="demoSubtleAction"
                        onClick={() => simulateExpiry(inq.id)}
                      >
                        10분 만료 상태 미리보기
                      </button>
                    </div>
                  )}
                </article>
              ))}
            </div>
          )}
        </div>
      </DemoPhone>
    </section>
  );

  const renderTerminalPanel = () => {
    const shadowEval =
      shadowEnabled && selectedInquiry
        ? evaluateShadowTrial(selectedInquiry, stock, shadowThreshold)
        : null;
    return (
      <section
        className="demoDeviceTerminal"
        aria-label="약사 응답 단말기 시연 화면"
      >
        <div className="demoTerminalBezel">
          <div className="demoTerminalTop">
            <div>
              <span className="demoRoleTag demoRoleStaff">
                iPad 카운터 단말기 시연
              </span>
              <h2>{activePharmacy.name}</h2>
            </div>
            <div className="demoTerminalMeta">
              <span className="demoCountChip">응답 대기 {waitingCount}건</span>
              <span className="demoCountChip" data-shadow={shadowEnabled}>
                시험 판정 {shadowEnabled ? "ON (참고용)" : "OFF"}
              </span>
            </div>
          </div>

          {terminalNotice && (
            <p className="demoInlineNotice" role="status">
              {terminalNotice}
            </p>
          )}

          <div className="demoTerminalSplit">
            <aside className="demoTerminalQueue" aria-label="도착 문의 목록">
              <div className="demoQueueTitle">
                <strong>문의 대기함</strong>
                <small>익명 문의 번호만 수신</small>
              </div>
              {inquiries.map((inq) => (
                <button
                  key={inq.id}
                  type="button"
                  className="demoQueueRow"
                  aria-current={selectedInquiry?.id === inq.id ? "true" : undefined}
                  onClick={() => setActiveInquiryId(inq.id)}
                >
                  <div className="demoQueueRowTop">
                    <span
                      className="demoStatusBadge"
                      data-status={inq.status}
                    >
                      {inq.status === "responded"
                        ? "응답 완료"
                        : inq.status === "expired"
                        ? "만료"
                        : inq.status === "received"
                        ? "접수됨"
                        : "새 문의"}
                    </span>
                    <small>{formatTime(inq.createdAt)}</small>
                  </div>
                  <strong>{inq.items[0]?.name}</strong>
                  <small>
                    {inq.items.length}품목 · 익명 번호 {inq.id}
                  </small>
                </button>
              ))}
            </aside>

            <div className="demoTerminalDetail">
              {selectedInquiry ? (
                <>
                  <div className="demoDetailHead">
                    <div>
                      <h3>익명 문의 {selectedInquiry.id}</h3>
                      <p className="demoCaption">
                        환자 이름·연락처·처방전 원본은 전달되지 않으며, 전 품목
                        수동 선택 후 전송합니다. (키보드 1·2·3·4 단축키 지원)
                      </p>
                    </div>
                    {selectedInquiry.status === "queued" && (
                      <button
                        type="button"
                        className="demoSecondaryBtn"
                        onClick={() => receiveInquiry(selectedInquiry.id)}
                      >
                        문의 수신 확인
                      </button>
                    )}
                  </div>

                  {shadowEval && (
                    <div
                      className="demoShadowBox"
                      data-tone={shadowEval.tone}
                      role="note"
                    >
                      <strong>[시험 판정] {shadowEval.label}</strong>
                      <p>{shadowEval.detail}</p>
                    </div>
                  )}

                  <div className="demoTerminalItems">
                    {selectedInquiry.items.map((item, idx) => {
                      const refStock = stock.find(
                        (s) => s.code === item.code && s.name === item.name,
                      );
                      const isEditable =
                        selectedInquiry.status === "queued" ||
                        selectedInquiry.status === "received";
                      return (
                        <div className="demoTerminalItemCard" key={item.code}>
                          <div className="demoTerminalItemHead">
                            <div>
                              <strong>
                                {idx + 1}. {item.name}
                              </strong>
                              <small>
                                {item.spec} · 코드 {item.code}
                              </small>
                            </div>
                            <span
                              className="demoStockHint"
                              data-stale={refStock?.stale ? "true" : "false"}
                            >
                              {refStock
                                ? `참고 CSV: ${refStock.quantity}${refStock.unit} (${formatTime(refStock.asOfIso)}${refStock.stale ? " · 재확인 필요" : ""})`
                                : "참고 CSV 기록 없음"}
                            </span>
                          </div>

                          {isEditable ? (
                            <div
                              className="demoChoiceGrid"
                              role="group"
                              aria-label={`${item.name} 수동 응답`}
                            >
                              {RESPONSE_CHOICES.map(([value, label, keyHint]) => (
                                <button
                                  key={value}
                                  type="button"
                                  className="demoChoiceBtn"
                                  aria-pressed={activeDraft[idx] === value}
                                  onClick={() =>
                                    setTerminalDrafts((prev) => ({
                                      ...prev,
                                      [selectedInquiry.id]: {
                                        ...prev[selectedInquiry.id],
                                        [idx]: value,
                                      },
                                    }))}
                                >
                                  <kbd>{keyHint}</kbd>
                                  <span>{label}</span>
                                </button>
                              ))}
                            </div>
                          ) : (
                            <div className="demoSavedRow">
                              <span
                                className="demoRespPill"
                                data-response={
                                  selectedInquiry.responses[idx] ?? "checking"
                                }
                              >
                                {RESPONSE_CHOICES.find(
                                  ([v]) => v === selectedInquiry.responses[idx],
                                )?.[1] ?? "응답 만료"}
                              </span>
                            </div>
                          )}
                        </div>
                      );
                    })}
                  </div>

                  {(selectedInquiry.status === "queued" ||
                    selectedInquiry.status === "received") && (
                    <div className="demoTerminalFooter">
                      <span>
                        {
                          selectedInquiry.items.filter((_, i) =>
                            Boolean(activeDraft[i])
                          ).length
                        }
                        /{selectedInquiry.items.length} 품목 선택 완료
                      </span>
                      <button
                        type="button"
                        className="button primaryButton"
                        disabled={!canSendTerminalResponse}
                        onClick={submitTerminalResponse}
                      >
                        환자에게 수동 응답 전송
                      </button>
                    </div>
                  )}
                </>
              ) : (
                <p className="demoCaption">선택된 문의가 없습니다.</p>
              )}
            </div>
          </div>
        </div>
      </section>
    );
  };

  const renderSettingsPanel = () => (
    <section
      className="demoSettingsStage"
      aria-label="약사 입장의 약국 설정 시연 화면"
    >
      <div className="demoSettingsGrid">
        <article className="demoSettingsCard">
          <div className="demoSettingsHead">
            <div>
              <span className="demoRoleTag demoRoleStaff">
                약국 초기 설정 공동 초안
              </span>
              <h2>{activePharmacy.name} 기본 설정</h2>
            </div>
            <span className="demoCountChip">초안 v{setupVersion}</span>
          </div>
          <p className="demoCaption">
            운영자 대리 준비 내용이나 약국 안내 문구를 붙여넣어 초안을 채우고,
            검토 후 명시적으로 저장합니다. 공개 약국 디렉터리와 자동 회신은
            변경하지 않습니다.
          </p>

          <label className="demoFieldLabel">
            약국 정보 붙여넣기 (자동 채우기)
            <textarea
              rows={4}
              value={setupPaste}
              onChange={(e) => setSetupPaste(e.target.value)}
              placeholder={"주소: 서울특별시 종로구 사직로 120\n대표전화: 02-0000-1010\n영업시간: 월~금 09:00–20:00\n재고 파일: CSV"}
            />
          </label>
          <button
            type="button"
            className="demoSecondaryBtn"
            onClick={parseSetupPaste}
          >
            초안 자동 채우기
          </button>

          <div className="demoFormStack">
            <label className="demoFieldLabel">
              약국 주소
              <input
                value={setupAddress}
                onChange={(e) => setSetupAddress(e.target.value)}
              />
            </label>
            <label className="demoFieldLabel">
              대표전화
              <input
                value={setupPhone}
                onChange={(e) => setSetupPhone(e.target.value)}
              />
            </label>
            <label className="demoFieldLabel">
              영업시간
              <input
                value={setupHours}
                onChange={(e) => setSetupHours(e.target.value)}
              />
            </label>
            <label className="demoFieldLabel">
              재고 준비 방식
              <select
                value={setupSource}
                onChange={(e) =>
                  setSetupSource(e.target.value as "csv" | "pending")}
              >
                <option value="csv">공통 CSV 검증·반영 사용</option>
                <option value="pending">수동 응답만 사용 (재고 미연결)</option>
              </select>
            </label>
          </div>

          {setupStatus && (
            <p className="demoInlineNotice" role="status">
              {setupStatus}
            </p>
          )}
          <button
            type="button"
            className="button primaryButton"
            onClick={savePharmacySetup}
          >
            공유 초안 저장 (단말기·환자 안내 반영)
          </button>
        </article>

        <article className="demoSettingsCard">
          <div className="demoSettingsHead">
            <div>
              <span className="demoRoleTag demoRoleStaff">
                재고 CSV 2단계 반영 · 시험 판정
              </span>
              <h2>참고 재고 CSV & 시험 판정 설정</h2>
            </div>
            <span className="demoCountChip">현재 {stock.length}품목</span>
          </div>
          <p className="demoCaption">
            5열 정규 CSV를 먼저 검증·미리보기한 뒤 담당자가 명시적으로 확정해야
            반영됩니다. 기록 수량은 특정 기준시각의 참고 스냅샷이며 실시간 재고
            확정이 아닙니다.
          </p>

          <label className="demoFieldLabel">
            CSV 내용 (5열: 약품코드,약품명,재고수량,단위,재고기준시각)
            <textarea
              rows={5}
              value={csvInput}
              onChange={(e) => setCsvInput(e.target.value)}
            />
          </label>
          <div className="demoButtonRow">
            <button
              type="button"
              className="demoSecondaryBtn"
              onClick={runCsvPreview}
            >
              1단계: CSV 검증 · 미리보기
            </button>
            <button
              type="button"
              className="demoSubtleAction"
              onClick={() => setCsvInput(SAMPLE_CSV)}
            >
              샘플 CSV 불러오기
            </button>
          </div>

          {csvNotice && (
            <p className="demoInlineNotice" role="status">
              {csvNotice}
            </p>
          )}

          {csvPreview && (
            <div className="demoCsvPreviewBox">
              {csvPreview.errors.length > 0 ? (
                <ul className="demoErrorList" role="alert">
                  {csvPreview.errors.map((err) => (
                    <li key={err}>{err}</li>
                  ))}
                </ul>
              ) : (
                <>
                  <p className="demoCaption">
                    미리보기 통과 ({csvPreview.rows.length}건 · 아직 반영 전)
                  </p>
                  <label className="demoCheckboxRow">
                    <input
                      type="checkbox"
                      checked={csvConfirmed}
                      onChange={(e) => setCsvConfirmed(e.target.checked)}
                    />
                    <span>
                      기준시각과 공식 품목명을 확인했으며 참고 재고로 반영합니다.
                    </span>
                  </label>
                  <button
                    type="button"
                    className="button primaryButton"
                    disabled={!csvConfirmed}
                    onClick={commitCsvStock}
                  >
                    2단계: 명시적 확정 반영
                  </button>
                </>
              )}
            </div>
          )}

          <div className="demoShadowSettings">
            <h3>시험 판정 모드 (기본 OFF)</h3>
            <p className="demoCaption">
              켜면 약사 단말기 내부에만 6시간 이내 CSV 기준 비교 결과를 표시합니다.
              환자에게 자동 회신하거나 재고를 변경하지 않습니다.
            </p>
            <div className="demoShadowControls">
              <label className="demoCheckboxRow">
                <input
                  type="checkbox"
                  checked={shadowEnabled}
                  onChange={(e) => setShadowEnabled(e.target.checked)}
                />
                <span>
                  단말기 시험 판정 {shadowEnabled ? "켜짐 (참고용)" : "꺼짐"}
                </span>
              </label>
              <label className="demoThresholdInput">
                기준 수량
                <input
                  type="number"
                  min={1}
                  max={1000}
                  value={shadowThreshold}
                  onChange={(e) =>
                    setShadowThreshold(
                      Math.max(1, Math.min(1000, Number(e.target.value) || 1)),
                    )}
                />
              </label>
            </div>
          </div>
        </article>
      </div>
    </section>
  );

  const modeChoice = hasFlutterApps && (
    <nav className="demoModeSwitch" aria-label="시연 환경">
      <button
        type="button"
        className="demoModeBtn"
        aria-pressed={liveMode}
        onClick={() =>
          chooseMode(true)}
      >
        서버 연동 앱
      </button>
      <button
        type="button"
        className="demoModeBtn"
        aria-pressed={!liveMode}
        onClick={() =>
          chooseMode(false)}
      >
        합성 데이터 시연
      </button>
    </nav>
  );

  return (
    <LocalizedContent>
      <main
        ref={stageRef}
        className="portalPage contentWidth demoShowcasePage demoLivePage"
        data-mode-transition={modeChanged ? "true" : undefined}
        data-presentation={presenting ? "true" : undefined}
      >
        <header className="demoLiveHeading">
          <div>
            <h1>약리 서비스 시연</h1>
            <p>
              {liveMode
                ? "환자가 보낸 문의가 약국의 답변으로 돌아오는 과정을 확인하세요."
                : "발표·평가용 인터랙티브 시연 · 합성 데이터"}
            </p>
          </div>
          <button
            ref={presentationButton}
            type="button"
            className="demoSecondaryBtn demoPresentationButton"
            onClick={() => void togglePresentation()}
          >
            {presenting ? "전체화면 종료" : "발표용 전체화면"}
          </button>
        </header>
        {hasFlutterApps && <FlutterDemoStage modeChoice={modeChoice} hidden={!liveMode} />}
        {hasFlutterApps && syntheticOpened && (
          <section className="demoFlutterStage demoSyntheticFlutterStage" aria-label="합성 데이터 시연" hidden={liveMode}>
            <div className="demoFlutterToolbar demoSyntheticModes">{modeChoice}</div>
            <iframe
              className="demoSyntheticAppFrame"
              src="/synthetic/index.html"
              title="약리 합성 시연 앱"
            />
          </section>
        )}
        {!hasFlutterApps && (
          <section className="demoFlutterStage" aria-label="합성 데이터 시연">
            <div className="demoFlutterToolbar demoSyntheticModes">
              {modeChoice}
              <button type="button" className="demoSecondaryBtn" onClick={resetDemo}>
                시연 초기화
              </button>
            </div>
            <nav className="demoModeSwitch demoDeviceSwitch demoSyntheticSwitch" aria-label="시연 화면 선택">
              {([
                ["split", "동시 시연 (핸드폰 + 약사 단말기)"],
                ["phone", "핸드폰 (사용자)"],
                ["terminal", "약사 응답 단말기"],
                ["settings", "약국 설정 (약사)"],
              ] as const).map(([id, label]) => (
                <button key={id} type="button" className="demoModeBtn"
                  aria-pressed={view === id} onClick={() => setView(id)}>
                  {label}
                </button>
              ))}
            </nav>
            <div className="demoSyntheticWorkspace">
              {view === "split" && (
                <div className="demoSplitStage">
                  {renderPhonePanel()}
                  {renderTerminalPanel()}
                </div>
              )}
              {view === "phone" && (
                <div className="demoSingleStage demoSinglePhone">
                  <header className="demoFlutterGuide">
                    <h2>품목을 고르고 문의를 보내세요</h2>
                    <p>합성 약품과 약국으로 흐름을 연습할 수 있어요.</p>
                    <ol className="demoFlutterSteps">
                      <li>약품명과 함량 확인</li>
                      <li>약국 선택 후 문의 보내기</li>
                      <li>약사 단말기로 전환해 답변하기</li>
                    </ol>
                  </header>
                  {renderPhonePanel()}
                </div>
              )}
              {view === "terminal" && (
                <div className="demoSingleStage demoSingleTerminal">{renderTerminalPanel()}</div>
              )}
              {view === "settings" && renderSettingsPanel()}
            </div>
          </section>
        )}
      </main>
    </LocalizedContent>
  );
}
