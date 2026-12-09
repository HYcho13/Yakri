import { useEffect, useState } from "react";
import type { GuidePublication, PharmacySetup, PharmacySetupRepository } from "./pharmacySetupRepository";

export function PharmacyGuidePublication({ pharmacyId, draft, read, save }: {
  pharmacyId: string;
  draft: PharmacySetup;
  read: NonNullable<PharmacySetupRepository["readGuidePublication"]>;
  save: NonNullable<PharmacySetupRepository["saveGuidePublication"]>;
}) {
  const [record, setRecord] = useState<GuidePublication>();
  const [showHours, setShowHours] = useState(false);
  const [showStock, setShowStock] = useState(false);
  const [notice, setNotice] = useState("");
  const [saving, setSaving] = useState(false);
  const [revision, setRevision] = useState(0);

  useEffect(() => {
    let active = true;
    read(pharmacyId).then((publication) => {
      if (!active) return;
      setRecord(publication);
      setShowHours(publication.hours !== null);
      setShowStock(publication.stock_enabled);
    }).catch(() => {
      if (active) setNotice("이 약국의 길잡이 공개 설정을 불러오지 못했어요.");
    });
    return () => { active = false; };
  }, [pharmacyId, read, revision]);

  async function submit() {
    if (!record || saving) return;
    setSaving(true);
    setNotice("");
    try {
      const next = await save(pharmacyId, record.version, showHours ? draft.version : null, showStock);
      setRecord(next);
      setNotice("길잡이 공개 설정을 저장했어요.");
    } catch {
      setRecord(undefined);
      setRevision((value) => value + 1);
      setNotice("저장하지 못했어요. 최신 설정을 불러온 뒤 다시 확인해 주세요.");
    } finally {
      setSaving(false);
    }
  }

  return (
    <section className="pharmacyGuidePublication" aria-label="길잡이 공개 설정">
      <h3>길잡이 공개 설정</h3>
      {notice && <p role="status">{notice}</p>}
      {record && (
        <form onSubmit={(event) => { event.preventDefault(); void submit(); }}>
          <fieldset disabled={saving}>
            <legend>환자 앱에 공개할 정보</legend>
            {record.hours && <p>현재 공개 시간 · {record.hours}</p>}
            <label>
              <input type="checkbox" checked={showHours} disabled={!draft.hours && !showHours}
                onChange={(event) => setShowHours(event.target.checked)} />
              저장된 영업시간 공개 {draft.hours && <>· {draft.hours}</>}
            </label>
            <label>
              <input type="checkbox" checked={showStock}
                onChange={(event) => setShowStock(event.target.checked)} />
              최근 CSV 재고 기록의 보유 표시 공개
            </label>
          </fieldset>
          <button type="submit" className="smallButton" disabled={saving || (showHours && !draft.hours)}>
            공개 설정 저장
          </button>
        </form>
      )}
    </section>
  );
}
