import { LocalizedContent } from "../localization/LocalizedContent";
import {
  formatBusinessNumber,
  formatContactPhone,
  formattedChange,
  formattedDelete,
} from "../../utils/registrationInput";
import { useEffect, useRef, useState, type FormEvent } from "react";
import type { StaffWorkspaceRepository } from "./staffWorkspaceRepository";
export function PharmacistApplicationPanel({
  repo,
  email,
  onSubmitted,
}: {
  repo: StaffWorkspaceRepository;
  email: string;
  onSubmitted: () => Promise<void>;
}) {
  const [values, setValues] = useState({
    pharmacy_name: "",
    address: "",
    business_number: "",
    representative_name: "",
    opened_on: "",
    applicant: "",
    license: "",
    phone: "",
    birth: "",
  });
  const [birthConsent, setBirthConsent] = useState(false);
  const [businessConsent, setBusinessConsent] = useState(false),
    [proofConsent, setProofConsent] = useState(false),
    [expires, setExpires] = useState<string | null>(null),
    [license, setLicense] = useState<File | null>(null),
    [affiliation, setAffiliation] = useState<File | null>(null),
    [busy, setBusy] = useState(false),
    [error, setError] = useState("");
  const generation = useRef(0),
    alive = useRef(true),
    uploads = useRef<{
      license?: { file: File; path: string };
      affiliation?: { file: File; path: string };
    }>({});
  useEffect(() => {
    alive.current = true;
    generation.current++;
    setExpires(null);
    uploads.current = {};
    return () => {
      alive.current = false;
      generation.current++;
    };
  }, [email]);
  useEffect(() => {
    if (!expires) return;
    const ms = new Date(expires).getTime() - Date.now();
    if (ms <= 0) {
      setExpires(null);
      return;
    }
    const t = window.setTimeout(() => setExpires(null), ms);
    return () => window.clearTimeout(t);
  }, [expires]);
  const change = (key: keyof typeof values, value: string) => {
    generation.current++;
    setValues((v) => ({ ...v, [key]: value }));
    if (!["applicant", "license", "phone", "birth"].includes(key))
      setExpires(null);
  };
  async function verify() {
    if (!repo.verifyBusiness || busy) return;
    const gen = generation.current;
    setBusy(true);
    setError("");
    try {
      const until = await repo.verifyBusiness({
        email,
        pharmacy_name: values.pharmacy_name,
        address: values.address,
        business_number: values.business_number.replace(/\D/g, ""),
        representative_name: values.representative_name,
        opened_on: values.opened_on.replaceAll("-", ""),
        accepted_collection_consent: businessConsent,
      });
      if (alive.current && gen === generation.current) setExpires(until);
    } catch (e) {
      if (alive.current)
        setError(
          e instanceof Error ? e.message : "사업자 확인에 실패했습니다.",
        );
    } finally {
      if (alive.current) setBusy(false);
    }
  }
  async function submit(e: FormEvent) {
    e.preventDefault();
    if (
      busy ||
      !repo.uploadEvidence ||
      !license ||
      !affiliation ||
      !proofConsent ||
      !/^0[0-9]{8,10}$/.test(values.phone.replace(/\D/g, "")) ||
      (!!values.birth && !birthConsent) ||
      !expires ||
      new Date(expires).getTime() <= Date.now()
    )
      return;
    setBusy(true);
    setError("");
    const gen = generation.current;
    try {
      const attach = async (kind: "license" | "affiliation", file: File) => {
        const prev = uploads.current[kind];
        if (prev?.file === file) return prev.path;
        const path = await repo.uploadEvidence!(file, kind);
        uploads.current[kind] = { file, path };
        return path;
      };
      const l = await attach("license", license),
        a = await attach("affiliation", affiliation);
      if (!alive.current || gen !== generation.current) return;
      await repo.submitRegistration({
        pharmacyName: values.pharmacy_name,
        address: values.address,
        credentialKind: "pharmacist_license",
        credentialNumber: values.license,
        applicantName: values.applicant,
        contactPhone: values.phone.replace(/\D/g, ""),
        birthDate: values.birth || undefined,
        birthConsent,
        licenseObject: l,
        affiliationObject: a,
        consent: proofConsent,
      });
      if (alive.current) {
        setValues((v) => ({ ...v, license: "", applicant: "" }));
        setLicense(null);
        setAffiliation(null);
        await onSubmitted();
      }
    } catch (e) {
      if (alive.current)
        setError(
          e instanceof Error
            ? e.message
            : "접수하지 못했습니다. 신청 상태를 확인하고 다시 시도해 주세요.",
        );
    } finally {
      if (alive.current) setBusy(false);
    }
  }
  return (
    <LocalizedContent>
      {
        <form className="authForm" onSubmit={submit}>
          <h3>약사 확인 신청</h3>
          <p>사업자 공식 확인 후 면허·본인·약국 소속을 운영자가 검토합니다.</p>
          {error && <p role="alert">{error}</p>}
          {(
            [
              ["pharmacy_name", "약국명"],
              ["address", "약국 주소"],
              ["business_number", "사업자등록번호"],
              ["representative_name", "대표자명"],
              ["opened_on", "개업일자"],
            ] as const
          ).map(([key, label]) => (
            <label key={key}>
              {label}
              <input
                type={key === "opened_on" ? "date" : "text"}
                required
                disabled={busy}
                maxLength={key === "business_number" ? 12 : 300}
                inputMode={key === "business_number" ? "numeric" : undefined}
                autoComplete={key === "business_number" ? "off" : undefined}
                value={values[key]}
                onChange={(e) =>
                  key === "business_number"
                    ? formattedChange(e, formatBusinessNumber, (v) =>
                        change(key, v),
                      )
                    : change(key, e.target.value)
                }
                onKeyDown={(e) => {
                  if (key === "business_number")
                    formattedDelete(e, formatBusinessNumber, (v) =>
                      change(key, v),
                    );
                }}
              />
            </label>
          ))}
          <label>
            <input
              type="checkbox"
              checked={businessConsent}
              disabled={busy}
              onChange={(e) => {
                generation.current++;
                setBusinessConsent(e.target.checked);
                setExpires(null);
              }}
            />
            사업자번호·대표자명·개업일자·상호·주소의 국세청 조회에 동의합니다.
          </label>
          <button
            type="button"
            className="smallButton"
            disabled={busy || !businessConsent || !repo.verifyBusiness}
            onClick={() => void verify()}
          >
            공식 사업자 확인
          </button>
          <p role="status">
            {expires
              ? "사업자 확인 완료 · 입력 변경 또는 1시간 경과 시 다시 확인"
              : "사업자 확인이 필요합니다."}
          </p>
          <label>
            면허에 기재된 이름
            <input
              required
              minLength={2}
              maxLength={80}
              value={values.applicant}
              disabled={busy}
              onChange={(e) => change("applicant", e.target.value)}
            />
          </label>
          <label>
            연락처
            <input
              required
              type="tel"
              autoComplete="tel"
              value={values.phone}
              disabled={busy}
              onChange={(e) =>
                formattedChange(e, formatContactPhone, (v) =>
                  change("phone", v),
                )
              }
              onKeyDown={(e) =>
                formattedDelete(e, formatContactPhone, (v) =>
                  change("phone", v),
                )
              }
            />
          </label>
          <label>
            생년월일 (선택)
            <input
              type="date"
              min="1900-01-01"
              max={new Date().toISOString().slice(0, 10)}
              value={values.birth}
              disabled={busy}
              onChange={(e) => change("birth", e.target.value)}
            />
          </label>
          {values.birth && (
            <label>
              <input
                type="checkbox"
                checked={birthConsent}
                disabled={busy}
                onChange={(e) => setBirthConsent(e.target.checked)}
              />
              생년월일 수집·본인 대조에 동의합니다 (선택)
            </label>
          )}
          <label>
            약사면허 번호
            <input
              type="password"
              autoComplete="off"
              required
              pattern="[0-9][0-9\-]{3,29}"
              maxLength={30}
              value={values.license}
              disabled={busy}
              onChange={(e) => change("license", e.target.value)}
            />
          </label>
          <p>
            이름·면허종별·번호·발급 정보를 남기고 주민등록번호·집 주소는 가려
            주세요. 소속 자료는 재직증명서 또는 개설등록증 등 이름과 해당 약국을
            확인할 수 있는 자료입니다.
          </p>
          <label>
            면허 증빙
            <input
              type="file"
              accept="image/jpeg,image/png,application/pdf"
              required
              disabled={busy}
              onChange={(e) => setLicense(e.target.files?.[0] ?? null)}
            />
          </label>
          <label>
            약국 소속 자료
            <input
              type="file"
              accept="image/jpeg,image/png,application/pdf"
              required
              disabled={busy}
              onChange={(e) => setAffiliation(e.target.files?.[0] ?? null)}
            />
          </label>
          <p>각 5MB 이하 JPG/PNG/PDF. 지정된 검토자에게만 공개됩니다.</p>
          <label>
            <input
              type="checkbox"
              checked={proofConsent}
              disabled={busy}
              onChange={(e) => setProofConsent(e.target.checked)}
            />
            이름·연락처·면허번호·증빙의 수집·검토 및 보완 연락에 동의합니다.
            동의하지 않으면 약사 확인 신청을 할 수 없습니다.
          </label>
          <button
            className="button primaryButton"
            disabled={
              busy ||
              !expires ||
              !proofConsent ||
              !/^0[0-9]{8,10}$/.test(values.phone.replace(/\D/g, "")) ||
              (!!values.birth && !birthConsent) ||
              !license ||
              !affiliation ||
              !repo.uploadEvidence
            }
          >
            {busy ? "첨부 · 접수 중…" : "약국 담당자 등록 신청"}
          </button>
        </form>
      }
    </LocalizedContent>
  );
}
