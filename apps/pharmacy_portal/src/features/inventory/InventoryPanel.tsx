import { useId, useMemo, useRef, useState } from "react";
import "./inventory.css";
import {
  createInventoryRepository,
  inventoryCsvHeader,
  type InventoryRepository,
  type InventoryRow,
  inventoryTemplateUrl,
} from "./inventoryRepository";
import { PrintedInventoryImport } from "./PrintedInventoryImport";
import { useInventoryManagement } from "./useInventoryManagement";

function StockLine({ row }: { row: InventoryRow }) {
  return (
    <li className="inventoryStockLine">
      <div className="inventoryProduct">
        <strong>{row.display_name}</strong>
        <small>{row.product_code}</small>
      </div>
      <strong className="inventoryQuantity">
        {row.quantity.toLocaleString()} <span>{row.unit}</span>
      </strong>
      <div className="inventoryTimestamp">
        <span>{new Date(row.as_of).toLocaleString()} 기준</span>
        <small>
          {row.source_type === "mysql_demo"
            ? "MySQL 모의 데이터"
            : "CSV 재고 기록"}
          {row.is_stale ? " · 재확인 필요" : ""}
        </small>
      </div>
    </li>
  );
}
export function InventoryPanel(
  {
    repository,
    enableMysqlDemo =
      import.meta.env.VITE_ENABLE_INVENTORY_MYSQL_DEMO === "true",
  }: { repository?: InventoryRepository; enableMysqlDemo?: boolean },
) {
  const repo = useMemo(() => repository ?? createInventoryRepository(), [
    repository,
  ]);
  const vm = useInventoryManagement(repo);
  const fileInput = useRef<HTMLInputElement>(null);
  const fileId = useId();
  const [draftSearch, setDraftSearch] = useState("");
  const [ocrBusy, setOcrBusy] = useState(false);
  const controlsBusy = vm.busy || ocrBusy;
  const errors = vm.preview?.errors ?? [];
  const canCommit = !!vm.preview?.batch_id && !errors.length &&
    !!vm.preview?.rows.length;
  const step = vm.notice ? 3 : vm.file ? 2 : 1;
  const failed = !!vm.importError || !!errors.length;
  const selectFile = () => fileInput.current?.click();
  if (!repo) return <p role="alert">재고 서버 설정을 확인해 주세요.</p>;
  return (
    <section
      className="inventoryPanel"
      aria-label="약국 재고 관리"
      aria-busy={vm.busy}
    >
      <div className="inventoryHeading">
        <div>
          <h2>재고를 한 번에 가져오세요</h2>
          <p>CSV를 선택하고 내용을 확인한 뒤 반영해 주세요.</p>
        </div>
        {!!vm.pharmacies.length && (
          <label className="inventoryPharmacy">
            재고 관리 약국<select
              value={vm.selected}
              disabled={controlsBusy}
              onChange={(e) => vm.choose(e.target.value)}
            >
              {vm.pharmacies.map((p) => (
                <option key={p.pharmacy_id} value={p.pharmacy_id}>
                  {p.display_name}
                </option>
              ))}
            </select>
          </label>
        )}
      </div>
      <ol className="inventorySteps" aria-label="가져오기 진행">
        {["파일 선택", "내용 확인", "반영 완료"].map((label, index) => (
          <li
            key={label}
            aria-current={step === index + 1 ? "step" : undefined}
            data-complete={step > index + 1}
          >
            <span>{step > index + 1 ? "✓" : index + 1}</span>
            {label}
          </li>
        ))}
      </ol>
      {vm.scopeLoading && (
        <p className="inventoryMessage" role="status">
          소속 약국을 확인하고 있어요…
        </p>
      )}
      {vm.scopeError && (
        <div className="inventoryMessage inventoryError" role="alert">
          <p>{vm.scopeError}</p>
          <button className="smallButton" onClick={vm.retryScopes}>
            다시 확인
          </button>
        </div>
      )}
      {!vm.scopeLoading && !vm.scopeError && !vm.pharmacies.length && (
        <p className="inventoryMessage">
          재고를 관리할 수 있는 승인된 소속 약국이 없어요.
        </p>
      )}
      {!!vm.pharmacies.length && (
        <>
          <div className="inventoryImportGrid">
            <section
              className="inventoryCard inventorySource"
              aria-labelledby={`${fileId}-title`}
            >
              <header>
                <span className="inventorySectionNumber">01</span>
                <h3 id={`${fileId}-title`}>재고 파일</h3>
              </header>
              <div className={`inventoryFile ${vm.file ? "hasFile" : ""}`}>
                <svg
                  width="36"
                  height="42"
                  viewBox="0 0 36 42"
                  fill="none"
                  aria-hidden="true"
                >
                  <path
                    d="M8 2h14l10 10v26a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a4 4 0 0 1 4-4Z"
                    stroke="currentColor"
                    strokeWidth="2"
                  />
                  <path
                    d="M22 2v11h10M11 23h14M11 30h10"
                    stroke="currentColor"
                    strokeWidth="2"
                  />
                </svg>
                {vm.file
                  ? (
                    <>
                      <output
                        className="inventoryFileName"
                        aria-label="선택한 파일"
                      >
                        {vm.file.name}
                      </output>
                      <span className="inventoryFileMeta">
                        {vm.file.size !== null
                          ? `${
                            Math.max(1, Math.ceil(vm.file.size / 1024))
                          } KB · `
                          : ""}
                        {vm.operation === "prepare"
                          ? "내용 확인 중"
                          : vm.notice
                          ? "반영 결과 확인 완료"
                          : failed
                          ? "파일을 읽었어요 · 수정 필요"
                          : canCommit
                          ? "파일을 읽었어요 · 반영 전"
                          : "선택한 파일"}
                      </span>
                    </>
                  )
                  : (
                    <>
                      <strong>재고 CSV 파일을 선택해 주세요</strong>
                      <span className="inventoryFileMeta">
                        UTF-8 · 최대 1MB · 한 번에 500품목
                      </span>
                    </>
                  )}
                <input
                  ref={fileInput}
                  id={fileId}
                  className="inventoryNativeFile"
                  aria-hidden="true"
                  type="file"
                  aria-label="재고 CSV"
                  accept=".csv,text/csv"
                  tabIndex={-1}
                  disabled={controlsBusy}
                  onChange={(e) => {
                    const file = e.target.files?.[0];
                    e.target.value = "";
                    if (file) void vm.prepare(file);
                  }}
                />
                <div className="inventoryActions">
                  <button
                    className="button primaryButton"
                    disabled={controlsBusy}
                    onClick={selectFile}
                  >
                    {vm.file ? "다른 CSV 선택" : "CSV 파일 선택"}
                  </button>
                  {vm.file && (
                    <button
                      className="smallButton"
                      disabled={controlsBusy}
                      onClick={vm.resetImport}
                    >
                      선택 해제
                    </button>
                  )}
                </div>
              </div>
              <details className="inventoryHelp">
                <summary>CSV 양식·주의사항</summary>
                <p>
                  약품코드·약품명·수량·단위·기준시각의 5개 열을 사용하세요.
                  개인정보와 처방·판매 내역은 제외해 주세요.
                </p>
                <code>{inventoryCsvHeader}</code>
                <a
                  className="smallButton"
                  href={inventoryTemplateUrl}
                  download="yakri-inventory-template.csv"
                >
                  빈 CSV 양식 다운로드
                </a>
                <p>
                  양식에는 열 이름만 들어 있어요. 오류의 데이터 행 번호는 헤더를
                  제외하고 셉니다.
                </p>
              </details>
              <PrintedInventoryImport
                key={vm.selected}
                disabled={vm.busy}
                onDraftChange={vm.resetImport}
                onPrepare={vm.prepareDraft}
                onBusyChange={setOcrBusy}
              />
              {enableMysqlDemo && (
                <button
                  className="smallButton"
                  disabled={controlsBusy}
                  onClick={() => void vm.prepare()}
                >
                  MySQL 모의 DB 가져오기
                </button>
              )}
            </section>
            <section
              className={`inventoryCard inventoryReview ${
                failed ? "needsCorrection" : ""
              }`}
              aria-labelledby={`${fileId}-review`}
            >
              <header>
                <span className="inventorySectionNumber">02</span>
                <h3 id={`${fileId}-review`}>내용 확인</h3>
                <span
                  className={`inventoryBadge ${
                    failed ? "error" : canCommit || vm.notice ? "success" : ""
                  }`}
                >
                  {vm.operation === "prepare"
                    ? "검증 중"
                    : vm.operation === "commit"
                    ? "반영 중"
                    : vm.notice
                    ? "반영 완료"
                    : failed
                    ? "수정 필요"
                    : canCommit
                    ? "반영 가능"
                    : "파일 선택 대기"}
                </span>
              </header>
              {vm.busy && (
                <p className="inventoryMessage" role="status">
                  {vm.operation === "prepare"
                    ? "파일의 제품·수량·기준시각을 확인하고 있어요…"
                    : "확인한 재고를 반영하고 있어요…"}
                </p>
              )}
              {vm.importError && (
                <div className="inventoryMessage inventoryError" role="alert">
                  <strong>파일을 다시 확인해 주세요</strong>
                  <p>{vm.importError}</p>
                </div>
              )}
              {vm.notice && (
                <p className="inventoryMessage inventorySuccess" role="status">
                  {vm.notice}
                </p>
              )}
              {vm.preview && (
                <>
                  <div className="inventoryValidationSummary">
                    <strong>
                      {failed
                        ? `${errors.length}행을 확인해 주세요`
                        : `${vm.preview.rows.length}품목을 확인했어요`}
                    </strong>
                    <span>
                      일치 {vm.preview.rows.length}품목 · 오류 {errors.length}행
                    </span>
                  </div>
                  {!!errors.length && (
                    <>
                      <p className="inventoryErrorHelp">
                        오류가 있어 아직 재고를 반영할 수 없어요. 수정한 파일을
                        다시 선택해 주세요.
                      </p>
                      <ul
                        className="inventoryErrorList"
                        aria-label="파일 검증 오류"
                      >
                        {errors.map((e, index) => (
                          <li key={index}>
                            <strong>데이터 {e.row}행</strong>
                            <span>{e.message}</span>
                          </li>
                        ))}
                      </ul>
                      {errors.some((e) => e.message.includes("기준정보")) && (
                        <p className="inventoryHint">
                          운영 기준정보와 일치하는 약품코드가 필요해요. 로컬
                          전용 모의 코드는 이 서버에 등록되어 있지 않습니다.
                        </p>
                      )}
                    </>
                  )}
                  {!!vm.preview.rows.length && (
                    <ul
                      className="inventoryPreviewRows"
                      aria-label="반영할 재고 미리보기"
                    >
                      {vm.preview.rows.map((row) => (
                        <StockLine key={row.product_code} row={row} />
                      ))}
                    </ul>
                  )}
                  <p className="inventoryHint">
                    {vm.preview.source_type === "mysql_demo"
                      ? "MySQL 모의 데이터입니다. "
                      : ""}제품·수량·단위·기준시각을 대조해 주세요. 확정 전에는
                    재고가 바뀌지 않아요.
                  </p>
                  <div className="inventoryActions">
                    {canCommit
                      ? (
                        <button
                          className="button primaryButton"
                          disabled={controlsBusy}
                          onClick={() => void vm.commit()}
                        >
                          확인한 재고 반영
                        </button>
                      )
                      : (
                        <button
                          className="smallButton"
                          disabled={controlsBusy}
                          onClick={selectFile}
                        >
                          수정한 CSV 다시 선택
                        </button>
                      )}
                    <button
                      className="smallButton"
                      disabled={controlsBusy}
                      onClick={vm.resetImport}
                    >
                      미리보기 닫기
                    </button>
                  </div>
                </>
              )}
              {!vm.preview && !vm.busy && !vm.importError && !vm.notice && (
                <div className="inventoryReviewEmpty">
                  <strong>선택한 파일의 내용이 여기에 표시돼요</strong>
                  <p>약품 정보와 수량을 검증한 뒤 반영할 수 있어요.</p>
                </div>
              )}
            </section>
          </div>
          <section
            className="inventoryCard inventoryStock"
            aria-labelledby={`${fileId}-stock`}
          >
            <header>
              <div>
                <h3 id={`${fileId}-stock`}>
                  등록된 재고{" "}
                  <span className="inventoryCount">
                    {vm.total.toLocaleString()}품목
                  </span>
                </h3>
                <p>
                  기준시각의 재고 기록입니다. 실시간 잔량·조제 가능을 보증하지
                  않아요.
                </p>
              </div>
              <button
                className="smallButton"
                disabled={controlsBusy || vm.stockLoading}
                onClick={vm.refresh}
              >
                재고 새로고침
              </button>
            </header>
            <form
              className="inventorySearch"
              onSubmit={(e) => {
                e.preventDefault();
                vm.find(draftSearch);
              }}
            >
              <label>
                약품명·코드 검색<input
                  value={draftSearch}
                  onChange={(e) => setDraftSearch(e.target.value)}
                  maxLength={100}
                  disabled={controlsBusy}
                  placeholder="약품명 또는 코드를 입력해 주세요"
                />
              </label>
              <button className="smallButton" disabled={controlsBusy}>
                검색
              </button>
            </form>
            {vm.stockError && (
              <p className="inventoryMessage inventoryError" role="alert">
                {vm.stockError}
              </p>
            )}
            {vm.stockLoading && (
              <p className="inventoryHint" role="status">
                재고를 확인하고 있어요…
              </p>
            )}
            {!vm.stockLoading && !vm.stockError && !vm.rows.length && (
              <div className="inventoryStockEmpty">
                <strong>
                  {vm.search
                    ? "검색 결과가 없어요"
                    : "아직 등록된 재고가 없어요"}
                </strong>
                <p>
                  {vm.search
                    ? "제품명이나 코드를 다시 확인해 주세요."
                    : "CSV 파일을 가져와 내용을 확인한 뒤 반영해 주세요."}
                </p>
              </div>
            )}
            {!!vm.rows.length && (
              <ul className="inventoryStockList" aria-label="등록된 재고 목록">
                {vm.rows.map((row) => (
                  <StockLine key={row.product_code} row={row} />
                ))}
              </ul>
            )}
            <footer className="inventoryPagination">
              <span>
                {vm.total
                  ? `${vm.offset + 1}–${
                    Math.min(vm.offset + 50, vm.total)
                  } / ${vm.total}품목`
                  : "조회 0품목"}
              </span>
              <div>
                <button
                  className="smallButton"
                  disabled={controlsBusy || vm.stockLoading || !vm.offset}
                  onClick={() => vm.page(vm.offset - 50)}
                >
                  이전50품목
                </button>
                <button
                  className="smallButton"
                  disabled={controlsBusy || vm.stockLoading ||
                    vm.offset + 50 >= vm.total}
                  onClick={() => vm.page(vm.offset + 50)}
                >
                  다음50품목
                </button>
              </div>
            </footer>
          </section>
          <p className="inventoryFootnote">
            파일에 없는 품목은 변경하거나 품절로 처리하지 않습니다. 24시간 이전
            자료는 재확인이 필요해요.
          </p>
        </>
      )}
    </section>
  );
}
