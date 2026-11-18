import { useEffect, useId, useRef, useState } from "react";
import {
  type InventoryImageOcr,
  recognizeInventoryImage,
} from "./inventoryImageOcr";
import {
  confirmedPrintedInventoryCsv,
  emptyPrintedInventoryRow,
  parsePrintedInventoryText,
  type PrintedInventoryDraft,
} from "./printedInventory";

type Props = {
  disabled: boolean;
  recognize?: InventoryImageOcr;
  onDraftChange: () => void;
  onPrepare: (text: string, name: string) => Promise<void>;
  onBusyChange: (busy: boolean) => void;
};
const labels: [keyof PrintedInventoryDraft, string][] = [
  ["product_code", "약품코드"],
  ["display_name", "약품명"],
  ["quantity", "재고수량"],
  ["unit", "단위"],
  ["as_of", "재고기준시각"],
];
export function PrintedInventoryImport(
  {
    disabled,
    recognize = recognizeInventoryImage,
    onDraftChange,
    onPrepare,
    onBusyChange,
  }: Props,
) {
  const inputId = useId();
  const [name, setName] = useState("");
  const [previewUrl, setPreviewUrl] = useState("");
  const preview = useRef("");
  const releasePreview = () => {
    if (preview.current) URL.revokeObjectURL(preview.current);
    preview.current = "";
    setPreviewUrl("");
  };
  const [rows, setRows] = useState<PrintedInventoryDraft[]>([]);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");
  const [recognizing, setRecognizing] = useState(false);
  const [progress, setProgress] = useState(0);
  const [verified, setVerified] = useState(false);
  const active = useRef<AbortController | null>(null);
  const alive = useRef(true);
  const busyCallback = useRef(onBusyChange);
  busyCallback.current = onBusyChange;
  useEffect(() => {
    alive.current = true;
    const hide = () => {
      if (document.visibilityState !== "hidden") return;
      active.current?.abort();
      active.current = null;
      releasePreview();
      setRecognizing(false);
      setRows([]);
      setName("");
      setNotice("");
      setError("");
      setVerified(false);
      busyCallback.current(false);
    };
    document.addEventListener("visibilitychange", hide);
    return () => {
      document.removeEventListener("visibilitychange", hide);
      alive.current = false;
      active.current?.abort();
      releasePreview();
      busyCallback.current(false);
    };
  }, []);
  function cancel() {
    active.current?.abort();
    active.current = null;
    releasePreview();
    setRecognizing(false);
    onBusyChange(false);
    setNotice("인식을 취소했어요. 이미지는 저장하지 않았어요.");
  }
  async function read(file: File) {
    if (disabled || active.current) return;
    const controller = new AbortController();
    active.current = controller;
    onDraftChange();
    releasePreview();
    if (
      typeof URL.createObjectURL === "function" &&
      ["image/jpeg", "image/png"].includes(file.type)
    ) {
      try {
        preview.current = URL.createObjectURL(file);
        setPreviewUrl(preview.current);
      } catch {
        // Preview is optional; the OCR decoder still validates the actual image.
        preview.current = "";
      }
    }
    setName(file.name);
    setRows([]);
    setVerified(false);
    setError("");
    setNotice("");
    setProgress(0);
    setRecognizing(true);
    onBusyChange(true);
    try {
      const text = await recognize(file, {
        signal: controller.signal,
        onProgress: (value) => {
          if (alive.current && active.current === controller) {
            setProgress(Math.round(value * 100));
          }
        },
      });
      if (!alive.current || active.current !== controller) return;
      const extracted = parsePrintedInventoryText(text);
      setRows(extracted.length ? extracted : [emptyPrintedInventoryRow()]);
      setNotice(
        extracted.length
          ? `${extracted.length}행을 초안으로 읽었어요. 기준시각은 추정하지 않으니 원본을 보고 입력해 주세요.`
          : "표의 열을 구분하지 못했어요. 원본의 5개 항목을 직접 입력해 주세요.",
      );
    } catch (reason) {
      if (
        alive.current && active.current === controller &&
        !controller.signal.aborted
      ) {
        setError(
          reason instanceof Error
            ? reason.message
            : "이미지를 읽지 못했어요. 다시 선택해 주세요.",
        );
      }
    } finally {
      if (alive.current && active.current === controller) {
        active.current = null;
        setRecognizing(false);
        onBusyChange(false);
      }
    }
  }
  function update(next: PrintedInventoryDraft[]) {
    onDraftChange();
    setRows(next);
    setVerified(false);
    setError("");
  }
  async function prepare() {
    if (!verified || disabled || recognizing) return;
    try {
      const csv = confirmedPrintedInventoryCsv(rows);
      setError("");
      await onPrepare(csv, `${name || "직접입력"}.확인한-OCR.csv`);
    } catch (reason) {
      setError(
        reason instanceof Error
          ? reason.message
          : "입력한 항목을 확인해 주세요.",
      );
    }
  }
  return (
    <details className="inventoryPrintedImport">
      <summary>인쇄 재고표 사진으로 가져오기</summary>
      <p className="inventoryHint">
        JPG·PNG / 최대 10MB. 이미지는 브라우저 안에서만 인식하며 서버로 보내지
        않아요. 처방·환자 정보가 없는 재고 표만 선택해 주세요.
      </p>
      <label className="inventoryImagePicker" htmlFor={inputId}>
        재고표 이미지 선택
        <input
          id={inputId}
          type="file"
          accept="image/png,image/jpeg,.png,.jpg,.jpeg"
          disabled={disabled || recognizing}
          onChange={(event) => {
            const file = event.target.files?.[0];
            event.target.value = "";
            if (file) void read(file);
          }}
        />
      </label>
      {name && <p className="inventoryHint">선택한 이미지: {name}</p>}
      {previewUrl && (
        <figure className="inventoryOriginalPreview">
          <img src={previewUrl} alt="선택한 재고표 원본" />
          <figcaption>
            원본과 아래 초안을 대조해 주세요. 이미지는 이 화면에서만 표시해요.
          </figcaption>
        </figure>
      )}
      {recognizing && (
        <div role="status" className="inventoryMessage">
          <p>
            {progress
              ? `재고 표를 인식하고 있어요 · ${progress}%`
              : "한글·영문 인식 도구를 준비하고 있어요…"}
          </p>
          <progress max={100} value={progress} aria-label="재고표 인식 진행" />
          <button type="button" className="smallButton" onClick={cancel}>
            인식 취소
          </button>
        </div>
      )}
      {notice && <p role="status" className="inventoryHint">{notice}</p>}
      {error && (
        <p role="alert" className="inventoryMessage inventoryError">{error}</p>
      )}
      {!!rows.length && (
        <section className="inventoryOcrDraft" aria-label="재고표 인식 초안">
          <h4>OCR 초안 · 아직 재고에 반영되지 않았어요</h4>
          <p className="inventoryHint">
            원본과 한 행씩 대조해 수정해 주세요. 약품코드는 기준정보의 정확한
            코드가 필요해요. 수량·단위를 바꾸어 추정하거나 자동 환산하지
            않습니다.
          </p>
          {rows.map((row, index) => (
            <fieldset key={index} disabled={disabled || recognizing}>
              <legend>재고표 {index + 1}행</legend>
              <div className="inventoryOcrFields">
                {labels.map(([key, label]) => (
                  <label key={key}>
                    {label}
                    <input
                      aria-label={`${index + 1}행 ${label}`}
                      value={row[key]}
                      inputMode={key === "quantity" ? "numeric" : undefined}
                      maxLength={key === "display_name"
                        ? 200
                        : key === "as_of"
                        ? 40
                        : 64}
                      placeholder={key === "as_of"
                        ? "2026-11-17T15:00:00+09:00"
                        : undefined}
                      onChange={(event) =>
                        update(rows.map((old, n) =>
                          n === index
                            ? { ...old, [key]: event.target.value }
                            : old
                        ))}
                    />
                  </label>
                ))}
              </div>
              <button
                type="button"
                className="smallButton"
                onClick={() =>
                  update(rows.filter((_, n) =>
                    n !== index
                  ))}
              >
                {index + 1}행 삭제
              </button>
            </fieldset>
          ))}
          <label className="inventoryOcrVerification">
            <input
              type="checkbox"
              checked={verified}
              disabled={disabled || recognizing}
              onChange={(event) => setVerified(event.target.checked)}
            />
            <span>
              원본의 약품코드·품명·수량·단위·기준시각을 모두 대조했어요
            </span>
          </label>
        </section>
      )}
      <div className="inventoryActions">
        <button
          type="button"
          className="smallButton"
          disabled={disabled || recognizing || rows.length >= 500}
          onClick={() => update([...rows, emptyPrintedInventoryRow()])}
        >
          재고 행 직접 추가
        </button>
        {!!rows.length && (
          <button
            type="button"
            className="primaryButton"
            disabled={disabled || recognizing || !verified}
            onClick={() => void prepare()}
          >
            확인한 초안 검증하기
          </button>
        )}
        {(rows.length > 0 || name) && (
          <button
            type="button"
            className="smallButton"
            disabled={disabled || recognizing}
            onClick={() => {
              update([]);
              setName("");
              releasePreview();
              setNotice("");
            }}
          >
            초안 지우기
          </button>
        )}
      </div>
      <p className="inventoryHint">
        검증 후에도 ‘확인한 재고 반영’을 눌러야 저장돼요. 사진은 보관하지 않고
        확인한 5개 열만 CSV 재고 기록으로 전송합니다.
      </p>
    </details>
  );
}
