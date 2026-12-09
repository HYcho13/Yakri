import { useEffect, useState } from "react";
import { LocalizedContent } from "../localization/LocalizedContent";
import { parsePharmacySetup } from "./pharmacySetupInput";
import {
  type PharmacySetup,
  type PharmacySetupRepository,
  SetupDraftConflict,
  type SetupFields,
} from "./pharmacySetupRepository";
import { PharmacyGuidePublication } from "./PharmacyGuidePublication";
import "./pharmacy-setup.css";

function fieldsFrom(setup: PharmacySetup): SetupFields {
  const { address, phone, hours, inventory_source } = setup;
  return { address, phone, hours, inventory_source };
}

export function PharmacySetupEditor({ pharmacyId, repository, showGuidePublication }: {
  pharmacyId: string;
  repository: PharmacySetupRepository;
  showGuidePublication?: boolean;
}) {
  const [record, setRecord] = useState<PharmacySetup>();
  const [fields, setFields] = useState<SetupFields>();
  const [source, setSource] = useState("");
  const [revision, setRevision] = useState(0);
  const [saving, setSaving] = useState(false);
  const [stale, setStale] = useState(false);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");

  useEffect(() => {
    let current = true;
    setRecord(undefined);
    setError("");
    setNotice("");
    repository.read(pharmacyId).then((item) => {
      if (!current) return;
      setRecord(item);
      setFields(fieldsFrom(item));
      setStale(false);
    }).catch((err: Error) => {
      if (current) setError(err.message);
    });
    return () => {
      current = false;
    };
  }, [pharmacyId, repository, revision]);

  function generate() {
    if (!fields || !record) return;
    setError("");
    setNotice("");
    try {
      const result = parsePharmacySetup(source, record.pharmacy_name, fields);
      setFields(result.fields);
      setSource("");
      setNotice(
        result.ignored > 0
          ? "지원하지 않는 항목은 건너뛰었어요. 아래 초안을 확인해 주세요."
          : "기본 정보 초안을 채웠어요. 저장하기 전에 확인해 주세요.",
      );
    } catch (err) {
      setError((err as Error).message);
    }
  }

  async function save() {
    if (!record || !fields || saving || stale) return;
    setSaving(true);
    setError("");
    setNotice("");
    try {
      const updated = await repository.save(pharmacyId, record.version, fields);
      setRecord(updated);
      setFields(fieldsFrom(updated));
      setNotice("약국 초기 설정 초안을 공유했어요.");
    } catch (err) {
      const conflict = err instanceof SetupDraftConflict;
      setStale(conflict);
      setError(
        conflict
          ? "다른 담당자가 먼저 저장했어요. 최신 초안을 다시 불러와 주세요."
          : (err as Error).message,
      );
    } finally {
      setSaving(false);
    }
  }

  return (
    <LocalizedContent>
      <div className="pharmacySetupEditor">
        {error && <p role="alert">{error}</p>}
        {notice && <p role="status">{notice}</p>}
        {(stale || (!record && error)) && (
          <button
            type="button"
            className="smallButton"
            onClick={() => setRevision((n) => n + 1)}
          >
            다시 불러오기
          </button>
        )}
        {!record && !error && <p role="status">약국 정보를 불러오고 있어요.</p>}
        {record && fields && (
          <>
            <p className="pharmacySetupName">
              <strong>{record.pharmacy_name}</strong>
            </p>
            <label>
              약국 정보 붙여넣기
              <textarea
                rows={4}
                maxLength={1600}
                value={source}
                disabled={saving}
                placeholder={"주소: …\n대표전화: …\n영업시간: …\n재고 파일: CSV"}
                onChange={(event) => setSource(event.target.value)}
              />
            </label>
            <p className="pharmacySetupHint">
              약국의 공개 정보만 항목별로 한 줄씩 입력해 주세요.
            </p>
            <button
              type="button"
              className="smallButton"
              disabled={saving || !source.trim()}
              onClick={generate}
            >
              초안 자동 채우기
            </button>
            <form
              onSubmit={(event) => {
                event.preventDefault();
                void save();
              }}
            >
              <fieldset disabled={saving || stale}>
                <legend>초안 검토</legend>
                <label>
                  주소<input
                    value={fields.address}
                    maxLength={240}
                    onChange={(event) =>
                      setFields({ ...fields, address: event.target.value })}
                  />
                </label>
                <label>
                  대표전화<input
                    type="tel"
                    value={fields.phone}
                    maxLength={24}
                    pattern={String.raw`[+0-9\(\) \-]*`}
                    onChange={(event) =>
                      setFields({ ...fields, phone: event.target.value })}
                  />
                </label>
                <label>
                  영업시간<input
                    value={fields.hours}
                    maxLength={240}
                    onChange={(event) =>
                      setFields({ ...fields, hours: event.target.value })}
                  />
                </label>
                <label>
                  재고 파일 준비
                  <select
                    value={fields.inventory_source}
                    onChange={(event) =>
                      setFields({
                        ...fields,
                        inventory_source: event.target.value === "csv"
                          ? "csv"
                          : "pending",
                      })}
                  >
                    <option value="pending">준비 중</option>
                    <option value="csv">CSV 파일 있음</option>
                  </select>
                </label>
              </fieldset>
              <p className="pharmacySetupHint">
                {record.inventory_count > 0
                  ? <>등록된 CSV 재고 기록 {record.inventory_count}건</>
                  : "재고 관리에서 CSV 재고를 먼저 등록해 주세요."}
              </p>
              <p className="pharmacySetupHint">
                저장한 초안은 운영팀과 해당 약국 담당자가 함께 볼 수 있어요.
              </p>
              <button
                type="submit"
                className="button primaryButton"
                disabled={saving || stale}
              >
                {saving ? "저장 중…" : "공유 초안 저장"}
              </button>
            </form>
            {showGuidePublication && repository.readGuidePublication && repository.saveGuidePublication && (
              <PharmacyGuidePublication
                key={pharmacyId}
                pharmacyId={pharmacyId}
                draft={record}
                read={repository.readGuidePublication}
                save={repository.saveGuidePublication}
              />
            )}
          </>
        )}
      </div>
    </LocalizedContent>
  );
}
