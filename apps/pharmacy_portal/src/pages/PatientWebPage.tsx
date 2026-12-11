import { LocalizedContent } from "../features/localization/LocalizedContent";
import { ProjectInquiryPanel } from "../features/patient/ProjectInquiryPanel";
import { createProjectPharmacyRepository } from "../features/patient/projectPharmacyRepository";
import {
  FormEvent,
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
} from "react";
import { RoadLoader } from "../components/RoadLoader";
import { PatientAccountPanel } from "../features/patient/PatientAccountPanel";
import { createConfiguredPatientAccountRepository } from "../features/patient/patientAccountRepository";
import type { PatientAccountRepository } from "../features/patient/patientAccountRepository";
import {
  createConfiguredPatientRepository,
  type MedicineResult,
  type NearbyPharmacy,
  type PatientRepository,
  type PharmacyRegion,
} from "../features/patient/patientRepository";
import { useGeolocation } from "../hooks/useGeolocation";
import { authCallbackMessage } from "../features/patient/authCallback";
import { useMedicineSearch } from "../features/patient/useMedicineSearch";
import { isLivePresentation } from "../features/presentation/LivePatientShell";

const SEARCH_RADIUS_METERS = 1_500;
// 지역 대표 좌표는 시/군/구 중심이라 기기 위치보다 넓게 잡아야 의미가 있다. RPC 상한은 5000m.
const REGION_RADIUS_METERS = 5_000;

/** 조회 기준점. 기기 위치일 수도, 사용자가 고른 지역일 수도 있다. */
type SearchOrigin =
  | { kind: "device"; latitude: number; longitude: number }
  | { kind: "region"; label: string; latitude: number; longitude: number };

const LOCATION_ERROR_MESSAGES = {
  denied:
    "위치 권한이 거부됐어요. 주소창 왼쪽 자물쇠 아이콘에서 위치 접근을 허용한 뒤 다시 시도해 주세요.",
  unsupported: "이 브라우저에서는 위치를 확인할 수 없어요.",
  error:
    "위치를 가져오지 못했어요. 실내에서는 시간이 걸릴 수 있으니 잠시 후 다시 시도해 주세요.",
} as const;

/** 1km 미만은 m, 그 이상은 소수 한 자리 km로 보여준다. */
function formatDistance(meters: number): string {
  return meters < 1000 ? `${meters}m` : `${(meters / 1000).toFixed(1)}km`;
}

function medicineHeading(medicine: MedicineResult) {
  const detailIndex = medicine.displayName.lastIndexOf("_(");
  return {
    name: detailIndex < 0
      ? medicine.displayName
      : medicine.displayName.slice(0, detailIndex),
    details: [
      detailIndex < 0
        ? medicine.strength
        : medicine.displayName.slice(detailIndex + 2).replace(")", ""),
      medicine.dosageForm,
      medicine.manufacturer,
    ]
      .filter(Boolean)
      .join(" · "),
  };
}

export function PatientWebPage({
  repository: injectedRepository,
  accountRepository: injectedAccountRepository,
  nearbyOnly = false,
}: {
  repository?: PatientRepository | null;
  accountRepository?: PatientAccountRepository | null;
  nearbyOnly?: boolean;
} = {}) {
  // Capture errors before the Auth client removes callback URL parameters.
  const [callbackMessage] = useState(() =>
    authCallbackMessage(window.location.search, window.location.hash)
  );
  const configuredRepository = useMemo(
    () => createConfiguredPatientRepository(),
    [],
  );
  const configuredAccountRepository = useMemo(
    () =>
      injectedAccountRepository === undefined
        ? createConfiguredPatientAccountRepository()
        : null,
    [injectedAccountRepository],
  );
  const accountRepository = injectedAccountRepository === undefined
    ? configuredAccountRepository
    : injectedAccountRepository;
  const repository = injectedRepository === undefined
    ? configuredRepository
    : injectedRepository;
  const [searchAccountId, setSearchAccountId] = useState<string | null>(null);
  const embedded = isLivePresentation();

  return (
    <LocalizedContent>
      {
        <main className="appPage patientLegacyPage contentWidth">
          {embedded ? (
            <section className="livePatientWelcome">
              <span>약국 방문 전, 약리로 먼저</span>
              <h1>필요한 약,<br /><em>방문 전에 확인해요.</em></h1>
              <p>약품을 직접 고르고, 연결된 약국에 문의해 보세요.</p>
            </section>
          ) : <section className="webIntro revealSection">
            <div className="productMeta">
              <span>YAKRI WEB</span>
              <span>MEDICINE / PHARMACY SEARCH</span>
            </div>
            <div className="productHeroBody">
              <h1>
                {nearbyOnly
                  ? (
                    <>
                      내 주변 <em>약국을 찾아보세요.</em>
                    </>
                  )
                  : (
                    <>
                      웹에서 약품과 <em>주변 약국을</em> 살펴보세요.
                    </>
                  )}
              </h1>
              <div className="productHeroDescription">
                <p>
                  {nearbyOnly
                    ? "약품을 고르지 않고 현재 위치나 지역으로 약국을 찾아볼 수 있어요."
                    : "약품 검색에는 공식 의약품 데이터를 사용합니다."}
                </p>
                <p>
                  주변 약국 목록은 시연용이며, 표시된 약국이 YakRi에 가입하거나
                  문의에 응답한다는 뜻은 아닙니다.
                </p>
              </div>
            </div>
            <div className="productHeroFoot">
              <span>SEARCH WITH CARE</span>
              <span>DEMO EXPERIENCE ↘</span>
            </div>
          </section>}
          {!embedded && (
            <p className="privacyNote" role="note">
            약국 목록은 해커톤 시연용입니다. 방문 전 영업 여부와 조제 상담 가능
            여부를 해당 약국에 직접 확인해 주세요.
            </p>
          )}
          {accountRepository && (
            embedded ? (
              <details className="liveAccountDetails" open={!searchAccountId || window.location.hash.includes("account=1")}>
                <summary>내 계정 및 설정</summary>
                <PatientAccountPanel compact repository={accountRepository} initialMessage={callbackMessage} onSearchAccessChange={setSearchAccountId} />
              </details>
            ) :
            <PatientAccountPanel
              repository={accountRepository}
              initialMessage={callbackMessage}
              onSearchAccessChange={setSearchAccountId}
            />
          )}
          {searchAccountId && (
            <PatientSearchContent
              key={searchAccountId}
              repository={repository}
              nearbyOnly={nearbyOnly}
            />
          )}
          {!accountRepository && (
            <p role="status">
              계정 서비스를 연결하지 못했어요. 잠시 후 다시 시도해 주세요.
            </p>
          )}
        </main>
      }
    </LocalizedContent>
  );
}

function PatientSearchContent({
  repository,
  nearbyOnly = false,
}: {
  repository: PatientRepository | null;
  nearbyOnly?: boolean;
}) {
  const projectRepository = useMemo(
    () => createProjectPharmacyRepository(),
    [],
  );
  const {
    query,
    submittedQuery,
    results,
    selected,
    searching,
    searchError,
    suggestions,
    suggestOpen,
    activeIndex,
    composing,
    changeQuery,
    search,
    selectMedicine: chooseMedicine,
    closeSuggestions,
    setSuggestOpen,
    setActiveIndex,
    setComposing,
  } = useMedicineSearch(repository);
  const inputRef = useRef<HTMLInputElement>(null);
  const [pharmacies, setPharmacies] = useState<NearbyPharmacy[] | null>(null);
  const [countError, setCountError] = useState<string | null>(null);
  const [countLoading, setCountLoading] = useState(false);
  const [regions, setRegions] = useState<PharmacyRegion[] | null>(null);
  const [regionsLoading, setRegionsLoading] = useState(false);
  const [regionsError, setRegionsError] = useState<string | null>(null);
  const [chosenRegion, setChosenRegion] = useState<PharmacyRegion | null>(null);
  const { state: location, request: requestLocation } = useGeolocation();
  const selectedHeading = selected ? medicineHeading(selected) : null;

  // 고른 지역이 기기 위치보다 우선한다. 사용자가 명시적으로 선택한 값이기 때문이다.
  const origin: SearchOrigin | null = chosenRegion
    ? {
      kind: "region",
      label: chosenRegion.regionLabel,
      latitude: chosenRegion.latitude,
      longitude: chosenRegion.longitude,
    }
    : location.status === "granted"
    ? {
      kind: "device",
      latitude: location.latitude,
      longitude: location.longitude,
    }
    : null;
  const radiusMeters = origin?.kind === "region"
    ? REGION_RADIUS_METERS
    : SEARCH_RADIUS_METERS;
  const locationFailed = location.status === "denied" ||
    location.status === "unsupported" ||
    location.status === "error";

  async function submit(event: FormEvent) {
    event.preventDefault();
    setPharmacies(null);
    setCountError(null);
    await search();
  }

  // 약품 선택과 기준점 확보는 순서가 정해져 있지 않다. 둘 다 준비된 시점에 조회한다.
  useEffect(() => {
    if (!repository || (!selected && !nearbyOnly) || !origin) return;
    const { latitude, longitude } = origin;
    let cancelled = false;
    setCountLoading(true);
    setCountError(null);
    repository
      .listNearbyPharmacies(latitude, longitude, radiusMeters)
      .then((nearby) => {
        if (!cancelled) setPharmacies(nearby);
      })
      .catch((caught: unknown) => {
        if (!cancelled) {
          setCountError(
            caught instanceof Error ? caught.message : "확인에 실패했어요.",
          );
        }
      })
      .finally(() => {
        if (!cancelled) setCountLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [
    repository,
    selected,
    nearbyOnly,
    origin?.kind,
    origin?.latitude,
    origin?.longitude,
    radiusMeters,
  ]);

  const loadRegions = useCallback(() => {
    if (!repository || regionsLoading) return;
    setRegionsLoading(true);
    setRegionsError(null);
    repository
      .listPharmacyRegions()
      .then(setRegions)
      .catch((caught: unknown) => {
        setRegionsError(
          caught instanceof Error
            ? caught.message
            : "지역 목록을 불러오지 못했어요.",
        );
      })
      .finally(() => setRegionsLoading(false));
  }, [repository, regionsLoading]);

  function selectMedicine(medicine: MedicineResult) {
    chooseMedicine(medicine);
    setPharmacies(null);
    setCountError(null);
  }

  function onLocate() {
    setPharmacies(null);
    setCountError(null);
    setChosenRegion(null);
    requestLocation();
  }

  function chooseRegion(label: string) {
    const found = regions?.find((region) => region.regionLabel === label) ??
      null;
    setPharmacies(null);
    setCountError(null);
    setChosenRegion(found);
  }

  function applySuggestion(medicine: MedicineResult) {
    selectMedicine(medicine);
  }

  function clearSearch() {
    changeQuery("");
    setPharmacies(null);
    setCountError(null);
    inputRef.current?.focus();
  }

  const directoryContent = (
    <>
      {!origin && location.status === "idle" && (
        <div className="emptyState">
          <div className="emptyRoute">◎</div>
          <h2>내 위치로 주변 약국을 확인해요</h2>
          <p>정확한 위치는 저장하지 않고 반경 계산에만 사용해요.</p>
          <button
            type="button"
            className="button primaryButton"
            onClick={onLocate}
          >
            내 위치 사용하기
          </button>
          <button type="button" className="linkButton" onClick={loadRegions}>
            위치 없이 지역으로 찾기
          </button>
        </div>
      )}
      {!origin && location.status === "locating" && (
        <div className="emptyState">
          <RoadLoader />
          <h2>위치를 확인하는 중이에요</h2>
        </div>
      )}
      {!origin && locationFailed && (
        <div className="portalAlert errorAlert" role="alert">
          <span>
            {LOCATION_ERROR_MESSAGES[
              location.status as keyof typeof LOCATION_ERROR_MESSAGES
            ]}
          </span>
          {location.status !== "unsupported" && (
            <button type="button" onClick={onLocate}>
              다시 시도
            </button>
          )}
        </div>
      )}
      {!origin &&
        (locationFailed ||
          regions !== null ||
          regionsLoading ||
          regionsError) &&
        (
          <div className="regionFallback">
            <h3>위치 없이 지역으로 찾기</h3>
            <p>
              위치 권한 없이도 지역을 골라 약국을 확인할 수 있어요. 거리는
              선택한 지역 중심 기준입니다.
            </p>
            {regionsError && (
              <div className="portalAlert errorAlert" role="alert">
                <span>{regionsError}</span>
                <button type="button" onClick={loadRegions}>
                  다시 시도
                </button>
              </div>
            )}
            {regionsLoading && <RoadLoader />}
            {!regionsLoading && regions === null && !regionsError && (
              <button
                type="button"
                className="button primaryButton"
                onClick={loadRegions}
              >
                지역 목록 불러오기
              </button>
            )}
            {!regionsLoading && regions !== null && (
              <label className="regionSelect">
                <span>지역 선택</span>
                <select
                  value={chosenRegion?.regionLabel ?? ""}
                  onChange={(event) => chooseRegion(event.target.value)}
                >
                  <option value="">지역을 선택해 주세요</option>
                  {regions.map((region) => (
                    <option key={region.regionLabel} value={region.regionLabel}>
                      {region.regionLabel} ({region.pharmacyCount})
                    </option>
                  ))}
                </select>
              </label>
            )}
          </div>
        )}
      {origin && countLoading && (
        <div className="emptyState">
          <RoadLoader />
          <h2>주변 약국을 확인하는 중이에요</h2>
        </div>
      )}
      {origin && !countLoading && countError && (
        <div className="portalAlert errorAlert" role="alert">
          {countError}
        </div>
      )}
      {origin &&
        !countLoading &&
        !countError &&
        pharmacies !== null &&
        (pharmacies.length > 0
          ? (
            <>
              <div className="resultHeader nearbyResultHeader">
                <div>
                  <small>
                    {origin.kind === "region"
                      ? `${origin.label} 중심`
                      : "내 위치 기준"} · 반경{" "}
                    {(radiusMeters / 1000).toFixed(1)}km · 가까운 순
                  </small>
                  <h2>주변 약국 {pharmacies.length}곳을 찾았어요</h2>
                </div>
                {origin.kind === "region" && (
                  <button
                    type="button"
                    className="smallButton"
                    onClick={onLocate}
                  >
                    내 위치로 찾기
                  </button>
                )}
              </div>
              <ul className="nearbyPharmacyList">
                {pharmacies.map((pharmacy) => (
                  <li key={pharmacy.pharmacyId} className="staggerItem">
                    <div className="nearbyPharmacyMain">
                      <strong translate="no">{pharmacy.displayName}</strong>
                      <small translate="no">{pharmacy.address}</small>
                    </div>
                    <div className="nearbyPharmacyMeta">
                      <b>{formatDistance(pharmacy.distanceMeters)}</b>
                      {pharmacy.phoneNumber && (
                        <a href={`tel:${pharmacy.phoneNumber}`}>
                          {pharmacy.phoneNumber}
                        </a>
                      )}
                    </div>
                  </li>
                ))}
              </ul>
              <p className="legalLine">
                시연용 약국 목록입니다. YakRi 참여·응답 여부를 보증하지 않아요.
                거리는 직선거리 기준이라 실제 이동 거리와 다를 수 있어요.
                {origin.kind === "region" &&
                  " 선택한 지역의 중심점에서 잰 거리이므로 실제 계신 위치와는 차이가 큽니다."}
              </p>
            </>
          )
          : (
            <div className="emptyState">
              <div className="emptyRoute">0</div>
              <h2>이 주변엔 표시할 약국이 없어요</h2>
              <p>다른 위치에서 다시 확인해 주세요.</p>
            </div>
          ))}
    </>
  );
  if (nearbyOnly) {
    return (
      <LocalizedContent>
        {
          <section className="nearbyHome" aria-label="주변 약국 찾기">
            {!repository
              ? (
                <p role="alert">
                  약국 조회 서비스를 연결하지 못했어요. 잠시 후 다시 시도해
                  주세요.
                </p>
              )
              : directoryContent}
            <a className="linkButton" href="#/web?view=patient">
              약품 이름으로 검색하기
            </a>
            <p className="privacyNote">
              위치 조회는 ‘내 위치 사용하기’를 눌렀을 때만 시작해요. 약국 목록은
              시연용이며 영업 여부는 방문 전에 확인해 주세요.
            </p>
          </section>
        }
      </LocalizedContent>
    );
  }
  return (
    <LocalizedContent>
      {
        <>
          <div className="webLayout">
            <section className="searchPanel panelReveal">
              <div className="panelTitle">
                <span className="iconTile" aria-hidden="true">
                  ⌕
                </span>
                <div>
                  <small>직접 검색</small>
                  <h2>어떤 약을 찾고 있나요?</h2>
                </div>
              </div>
              <form className="searchForm" onSubmit={submit}>
            <label htmlFor="medicine">처방전에서 확인한 약품명</label>
            <div className="searchRow">
              <div
                className="suggestField"
                onBlur={(event) => {
                  if (!event.currentTarget.contains(event.relatedTarget))
                    closeSuggestions();
                }}
              >
                <input
                  id="medicine"
                  ref={inputRef}
                  value={query}
                  onChange={(event) => {
                    changeQuery(event.target.value);
                  }}
                  onCompositionStart={() => setComposing(true)}
                  onCompositionEnd={() => setComposing(false)}
                  onFocus={() => {
                    if (!selected) setSuggestOpen(true);
                  }}
                  onKeyDown={(event) => {
                    if (
                      composing ||
                      event.nativeEvent.isComposing ||
                      event.keyCode === 229
                    ) {
                      if (event.key === "Enter") event.preventDefault();
                      return;
                    }
                    if (event.key === "Escape") closeSuggestions();
                    if (suggestOpen && suggestions.length > 0) {
                      if (
                        event.key === "ArrowDown" ||
                        event.key === "ArrowUp"
                      ) {
                        event.preventDefault();
                        const delta = event.key === "ArrowDown" ? 1 : -1;
                        setActiveIndex((current) =>
                          current < 0
                            ? delta > 0
                              ? 0
                              : suggestions.length - 1
                            : (current + delta + suggestions.length) %
                              suggestions.length,
                        );
                      }
                      if (event.key === "Enter" && activeIndex >= 0) {
                        event.preventDefault();
                        applySuggestion(suggestions[activeIndex]);
                      }
                    }
                  }}
                  placeholder="예: 타이레놀정 500mg"
                  autoComplete="off"
                  role="combobox"
                  aria-expanded={suggestOpen && suggestions.length > 0}
                  aria-controls={
                    suggestOpen && suggestions.length > 0
                      ? "medicine-suggestions"
                      : undefined
                  }
                  aria-activedescendant={
                    suggestOpen && activeIndex >= 0
                      ? `medicine-option-${activeIndex}`
                      : undefined
                  }
                  aria-describedby="medicine-search-help"
                  aria-autocomplete="list"
                  enterKeyHint="search"
                />
                {query && (
                  <button
                    className="clearSearch"
                    type="button"
                    aria-label="약품명 지우기"
                    onClick={clearSearch}
                  >
                    ×
                  </button>
                )}
                {suggestOpen && suggestions.length > 0 && (
                  <ul
                    className="suggestList"
                    id="medicine-suggestions"
                    role="listbox"
                    aria-label="약품 검색 후보"
                  >
                    {suggestions.map((medicine, index) => (
                      <li
                        key={medicine.productCode}
                        id={`medicine-option-${index}`}
                        role="option"
                        aria-selected={index === activeIndex}
                      >
                        <button
                          type="button"
                          tabIndex={-1}
                          onClick={() => applySuggestion(medicine)}
                        >
                          <strong>{medicineHeading(medicine).name}</strong>
                          <small>
                            {medicine.ingredientName ??
                              medicineHeading(medicine).details ??
                              ""}
                          </small>
                        </button>
                      </li>
                    ))}
                  </ul>
                )}
              </div>
              <button
                className="button primaryButton"
                type="submit"
                disabled={
                  !repository ||
                  searching ||
                  composing ||
                  query.trim().length < 2
                }
              >
                약품 찾기
              </button>
            </div>
            <small id="medicine-search-help" className="searchHelp">
              두 글자 이상 입력해 주세요. ↑↓로 후보를 이동하고 Enter로 선택할 수
              있어요.
            </small>
          </form>
              <div className="scanOption">
                <span>▣</span>
                <div>
                  <strong>처방전으로 찾기</strong>
                  <small>앱에서 촬영하고 인식 결과를 직접 확인해요</small>
                </div>
                <b>앱 전용</b>
              </div>
              <div className="privacyNote">
                <strong>개인정보 보호</strong>
                <p>
                  검색어와 대략적인 위치만 사용합니다. 정확한 위치는 약국에
                  제공하지 않습니다.
                </p>
              </div>
            </section>
            <section className="resultPanel panelReveal" aria-live="polite">
              {!repository && (
                <div className="emptyState resultContent">
                  <div className="emptyRoute">···</div>
                  <h2>Supabase 연결 설정이 필요해요</h2>
                  <p>
                    VITE_SUPABASE_URL과 VITE_SUPABASE_PUBLISHABLE_KEY를 설정해
                    주세요.
                  </p>
                </div>
              )}
              {repository && !searching && !searchError && results === null && (
                <div className="emptyState resultContent">
                  <div className="emptyRoute">···</div>
                  <h2>검색 결과가 여기에 표시됩니다</h2>
                  <p>
                    약품명을 입력하면 실제 공식 의약품 정보를 확인할 수 있어요.
                  </p>
                </div>
              )}
              {repository && searching && (
                <div className="emptyState resultContent">
                  <RoadLoader />
                  <h2>약품을 찾는 중이에요</h2>
                </div>
              )}
              {repository && !searching && searchError && (
                <div className="portalAlert errorAlert" role="alert">
                  {searchError}<button type="button" className="smallButton" onClick={() => void search()}>다시 검색</button>
                </div>
              )}
              {repository &&
                !searching &&
                results !== null &&
                results.length === 0 && (
                <div className="emptyState resultContent">
                  <div className="emptyRoute">···</div>
                  <h2>일치하는 약품을 찾지 못했어요</h2>
                  <p>제품명이나 성분명을 정확히 다시 입력해 주세요.</p>
                </div>
              )}
              {repository &&
                !searching &&
                results !== null &&
                results.length > 0 &&
                !selected && (
                <div className="resultContent" key={query}>
                  <div className="resultHeader">
                    <div>
                      <small>“{query}” 검색 결과</small>
                      <h2>{results.length}개 약품을 찾았어요</h2>
                    </div>
                  </div>
                  <div className="medicineList">
                    {results.map((medicine) => (
                      <article key={medicine.productCode}>
                        <span>Rx</span>
                        <div>
                          <strong translate="no">
                            {medicine.displayName}
                          </strong>
                          <small>
                            {[
                              medicine.strength,
                              medicine.dosageForm,
                              medicine.manufacturer,
                            ]
                              .filter(Boolean)
                              .join(" · ") || "규격 정보 없음"}
                          </small>
                        </div>
                        <button
                          type="button"
                          onClick={() =>
                            selectMedicine(medicine)}
                        >
                          선택
                        </button>
                      </article>
                    ))}
                  </div>
                </div>
              )}
              {selected && selectedHeading && (
                <div className="resultContent detailSwap">
                  <div className="resultHeader selectedMedicineHeader">
                    <div className="selectedMedicineInfo">
                      <small>선택한 약품</small>
                      <div className="selectedMedicineText">
                        <span className="selectedMedicineLabel">약 이름</span>
                        <h2 translate="no">{selectedHeading.name}</h2>
                        <span className="selectedMedicineLabel">세부 정보</span>
                        <p>
                          {selectedHeading.details ||
                            "등록된 세부 정보가 없어요"}
                        </p>
                      </div>
                    </div>
                    <button
                      type="button"
                      className="smallButton"
                      onClick={clearSearch}
                    >
                      다른 약 찾기
                    </button>
                  </div>
                  <a
                    className="smallButton officialMedicineLink"
                    href="https://nedrug.mfds.go.kr/searchDrug"
                    target="_blank"
                    rel="noopener noreferrer"
                  >
                    식약처에서 의약품 정보 확인
                  </a>
                  {projectRepository && (
                    <ProjectInquiryPanel
                      key={selected.productCode}
                      repository={projectRepository}
                      medicine={selected}
                    />
                  )}
                  {directoryContent}
                </div>
              )}
            </section>
          </div>
          <aside className="patientSearchNotice" aria-label="이용 안내">
            <strong>주변 약국은 시연용 목록이에요</strong>
            <p>
              YakRi 가입·문의 응답 여부를 뜻하지 않아요. 방문 전 영업 여부와
              조제 상담 가능 여부를 약국에 직접 확인해 주세요.
            </p>
          </aside>
        </>
      }
    </LocalizedContent>
  );
}
