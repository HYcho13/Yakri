import { useEffect, useId, useRef, useState, type FormEvent } from "react";
import type { InventoryRepository, InventoryRow } from "../inventory/inventoryRepository";
import { scanInventory } from "../inventory/scanInventory";
import { useWebsiteLanguage } from "../localization/websiteLanguage";

type Reply = { text: string; rows?: InventoryRow[]; total?: number; whole?: boolean };
type Props = {
  pharmacyId: string;
  pharmacyName: string;
  pending: number;
  inquiryCount: number;
  repository: InventoryRepository | null;
  onOpenWaiting: () => void;
};

export function StaffOperationsAssistant({
  pharmacyId, pharmacyName, pending, inquiryCount, repository, onOpenWaiting,
}: Props) {
  const { language } = useWebsiteLanguage();
  const en = language === "en";
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState("");
  const [busy, setBusy] = useState(false);
  const [reply, setReply] = useState<Reply>();
  const [visibleRows, setVisibleRows] = useState(5);
  const request = useRef(0);
  const sectionId = useId();

  useEffect(() => () => { request.current++; }, []);

  function queue() {
    request.current++;
    setBusy(false);
    setReply({ text: en
      ? `${pending} of the ${inquiryCount} latest inquiries need a response. Open the waiting queue and respond to each inquiry.`
      : `최근 조회한 문의 ${inquiryCount}건 중 응답 대기 ${pending}건입니다. 대기 목록에서 품목별 문의를 확인해 주세요.` });
  }

  async function stock(search: string) {
    if (!repository || !pharmacyId || busy) return;
    const ticket = ++request.current;
    setBusy(true);
    setReply(undefined);
    try {
      const { rows, total } = await repository.list(pharmacyId, search, 0);
      if (ticket !== request.current) return;
      const stale = rows.filter(row => row.is_stale).length;
      const zero = rows.filter(row => row.quantity === 0).length;
      const text = !total
        ? (en ? "No matching inventory record. Check the product code or the latest import." : "일치하는 재고 기록이 없어요. 품목 코드나 최근 업로드를 확인해 주세요.")
        : (en ? `Showing ${rows.length} of ${total} records. On this page, ${zero} have zero recorded units and ${stale} need a freshness check.` : `전체 ${total}개 기록 중 ${rows.length}개를 조회했어요. 이 페이지에서 기록 수량 0은 ${zero}개, 기준시각 재확인 대상은 ${stale}개예요.`);
      const needsCheck = (row: InventoryRow) => Number(row.quantity === 0 || row.is_stale);
      setReply({ text, rows: [...rows].sort((a, b) => needsCheck(b) - needsCheck(a)).slice(0, 5), total });
    } catch {
      if (ticket === request.current) setReply({ text: en
        ? "Inventory could not be read. Check your pharmacy permissions and try again."
        : "재고를 읽지 못했어요. 소속 약국 권한을 확인하고 다시 시도해 주세요." });
    } finally {
      if (ticket === request.current) setBusy(false);
    }
  }

  async function reviewAll() {
    if (!repository || !pharmacyId || busy) return;
    const ticket = ++request.current;
    setBusy(true);
    setReply(undefined);
    setVisibleRows(5);
    try {
      const review = await scanInventory(repository, pharmacyId, () => ticket === request.current);
      if (!review || ticket !== request.current) return;
      const { total, zero, stale, flagged } = review;
      const text = en
        ? `Checked ${total} records. ${zero} have zero recorded units, ${stale} need a freshness check, and ${flagged.length} need review in total.`
        : `재고 기록 ${total}개를 모두 점검했어요. 기록 수량 0은 ${zero}개, 기준시각 재확인은 ${stale}개이며 점검 대상은 중복을 제외해 ${flagged.length}개예요.`;
      setReply({ text, rows: flagged, total, whole: true });
    } catch {
      if (ticket === request.current) setReply({ text: en
        ? "The full inventory check could not be completed. Check your access or retry after stock updates finish."
        : "전체 점검을 완료하지 못했어요. 조회 권한을 확인하거나 재고 갱신이 끝난 뒤 다시 시도해 주세요." });
    } finally {
      if (ticket === request.current) setBusy(false);
    }
  }

  function search(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const term = query.trim();
    if (term) void stock(term);
  }

  function toggle() {
    request.current++;
    setBusy(false);
    setReply(undefined);
    setQuery("");
    setOpen(value => !value);
  }

  return <section className="workspaceAssistant">
    <button type="button" aria-expanded={open} aria-controls={sectionId} onClick={toggle}>
      {en ? "Pharmacy assistant" : "약국 업무 도우미"}
    </button>
    {open && <div id={sectionId} className="workspaceAssistantBody">
      <h2>{en ? "Pharmacy assistant" : "약국 업무 도우미"}</h2>
      <p>{pharmacyName} · {en ? "Inventory records and inquiry guidance" : "재고 기록과 문의 현황 안내"}</p>
      <div className="workspaceAssistantActions">
        <button type="button" onClick={queue}>{en ? "Summarize inquiries" : "문의 현황 요약"}</button>
        <button type="button" onClick={onOpenWaiting}>{en ? "Open waiting inquiries" : "응답 대기 문의 보기"}</button>
        <button type="button" disabled={!repository || busy} onClick={() => void reviewAll()}>
          {en ? "Check all inventory records" : "전체 재고 점검"}
        </button>
      </div>
      {repository ? <form onSubmit={search} className="workspaceAssistantActions">
        <label>{en ? "Product name or code" : "약품명 또는 품목 코드"}
          <input value={query} maxLength={100} onChange={event => setQuery(event.target.value)} />
        </label>
        <button disabled={!query.trim() || busy} type="submit">{en ? "Search inventory" : "재고 기록 조회"}</button>
      </form> : <p>{en ? "This pharmacy's inventory access could not be verified." : "이 약국의 재고 조회 권한을 확인할 수 없어요."}</p>}
      <div aria-live="polite" aria-busy={busy}>
        {busy && <p>{en ? "Reading inventory records…" : "재고 기록을 조회하고 있어요."}</p>}
        {reply && <><p>{reply.text}</p>
          {!!reply.rows?.length && <ul>{reply.rows.slice(0, visibleRows).map(row => (
            <li key={row.product_code}><strong>{row.display_name}</strong>
              <span> · {row.quantity} {row.unit} · {en ? "as of" : "기준"} {new Date(row.as_of).toLocaleString(en ? "en-US" : "ko-KR")}
                {row.is_stale && (en ? " · recheck" : " · 재확인 필요")}
              </span>
              {reply.whole && <button type="button" onClick={() => {
                setQuery(row.product_code);
                void stock(row.product_code);
              }}>{en ? "View record" : "기록 보기"}</button>}
            </li>
          ))}</ul>}
          {reply.whole && (reply.rows?.length ?? 0) > visibleRows &&
            <button type="button" onClick={() => setVisibleRows(count => count + 10)}>{en ? "Show more" : "더 보기"}</button>}
          {reply.whole && <small>{en
            ? "A record may be counted under both checks. Recorded quantities can differ from current stock."
            : "두 점검 조건에 함께 해당할 수 있어요. 기록 수량은 현재 재고와 다를 수 있어요."}</small>}
          {!reply.whole && (reply.total ?? 0) > 0 && <small>{en
            ? "Up to five entries from the retrieved page. Recorded quantities can differ from current stock."
            : "조회한 페이지에서 최대 5개를 표시해요. 기록 수량은 현재 재고와 다를 수 있어요."}</small>}
        </>}
      </div>
    </div>}
  </section>;
}
