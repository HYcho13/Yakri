import { LocalizedContent } from "../localization/LocalizedContent";
import {
  formatBusinessNumber,
  formatContactPhone,
  formattedChange,
  formattedDelete,
} from "../../utils/registrationInput";
import { useEffect, useRef, useState, type FormEvent } from "react";
import type { PharmacyClaimRequestDraft } from "./types";
import "../../styles/claimApplication.css";
export function ClaimApplicationPanel({
  busy,
  error,
  onSubmit,
  onUpload,
  initialName = "",
  initialAddress = "",
  email = "",
  supplement = false,
  reviewNote = "",
  loadDraft,
}: {
  busy: boolean;
  error: string | null;
  onSubmit: (draft: PharmacyClaimRequestDraft) => void;
  onUpload?: (file: File, kind: "license" | "affiliation") => Promise<string>;
  initialName?: string;
  initialAddress?: string;
  email?: string;
  supplement?: boolean;
  reviewNote?: string;
  loadDraft?: () => Promise<PharmacyClaimRequestDraft | null>;
}) {
  const [values, setValues] = useState({
    name: initialName,
    address: initialAddress,
    applicant: "",
    phone: "",
    business: "",
    license: "",
    birth: "",
    note: "",
  });
  const [consent, setConsent] = useState(false),
    [birthConsent, setBirthConsent] = useState(false),
    [uploading, setUploading] = useState(false),
    [uploadError, setUploadError] = useState("");
  const [paths, setPaths] = useState<{
    license?: string;
    affiliation?: string;
  }>({});
  const [filenames, setFilenames] = useState<{
    license?: string;
    affiliation?: string;
  }>({});
  const uploadingRef = useRef(false);
  const [draftLoading, setDraftLoading] = useState(!!loadDraft);
  useEffect(() => {
    let active = true;
    if (loadDraft)
      loadDraft()
        .then((d) => {
          if (active && d) {
            setValues((v) => ({
              ...v,
              name: d.pharmacyName,
              address: d.address,
              applicant: d.applicantName ?? "",
              phone: formatContactPhone(d.phoneNumber ?? ""),
              business: formatBusinessNumber(d.businessNumber ?? ""),
              license: d.licenseNumber ?? "",
              birth: d.birthDate ?? "",
              note: d.note ?? "",
            }));
            setPaths({
              license: d.licenseObject,
              affiliation: d.affiliationObject,
            });
            setFilenames({
              license: d.licenseObject ? "기존 면허 자료 유지" : undefined,
              affiliation: d.affiliationObject
                ? "기존 소속 자료 유지"
                : undefined,
            });
          }
        })
        .catch(() => {
          if (active)
            setUploadError("기존 자료를 불러오지 못했어요. 다시 열어 주세요.");
        })
        .finally(() => {
          if (active) setDraftLoading(false);
        });
    return () => {
      active = false;
    };
  }, [loadDraft]);

  const update = (key: keyof typeof values, value: string) =>
    setValues((v) => ({ ...v, [key]: value }));
  async function attach(
    file: File | undefined,
    kind: "license" | "affiliation",
  ) {
    if (!file || !onUpload || uploadingRef.current) return;
    if (!consent) {
      setUploadError("신청 정보 수집 동의에 먼저 체크해 주세요.");
      return;
    }
    uploadingRef.current = true;
    setUploading(true);
    setUploadError("");
    try {
      const path = await onUpload(file, kind);
      setPaths((p) => ({ ...p, [kind]: path }));
      setFilenames((p) => ({ ...p, [kind]: file.name }));
    } catch (e) {
      setUploadError((e as Error).message);
    } finally {
      uploadingRef.current = false;
      setUploading(false);
    }
  }
  const ready =
    !!values.applicant.trim() &&
    /^0\d{8,10}$/.test(values.phone.replace(/\D/g, "")) &&
    /^\d{10}$/.test(values.business.replace(/\D/g, "")) &&
    /^\d{4,12}$/.test(values.license) &&
    consent &&
    !!paths.license &&
    !!paths.affiliation &&
    (!values.birth || birthConsent);
  function submit(e: FormEvent) {
    e.preventDefault();
    if (!ready || busy || uploading) return;
    onSubmit({
      pharmacyName: values.name.trim(),
      address: values.address.trim(),
      applicantName: values.applicant.trim(),
      phoneNumber: values.phone.replace(/\D/g, ""),
      businessNumber: values.business.replace(/\D/g, ""),
      licenseNumber: values.license,
      licenseObject: paths.license,
      affiliationObject: paths.affiliation,
      birthDate: values.birth || undefined,
      birthConsent,
      collectionConsent: consent,
      note: values.note.trim(),
    });
  }
  return (
    <LocalizedContent>
      {
        <section className="claimApplication">
          <header>
            <p className="eyebrow">PHARMACY APPLICATION</p>
            <h1>
              {supplement ? "가입 신청 자료 보완" : "약국 계정 연결 신청"}
            </h1>
            <p>신청자와 약국 정보를 확인한 뒤 관리자가 승인합니다.</p>
          </header>
          {reviewNote && (
            <aside className="claimReviewNote" role="status">
              <strong>관리자 보완 요청</strong>
              <p>{reviewNote}</p>
            </aside>
          )}
          {draftLoading && <p role="status">기존 신청 자료를 불러오는 중…</p>}
          <form onSubmit={submit}>
            <fieldset disabled={busy || uploading}>
              <legend>01 · 신청자 정보</legend>
              <div className="claimFormGrid">
                <label>
                  신청자 이름
                  <input
                    required
                    minLength={2}
                    maxLength={80}
                    autoComplete="name"
                    value={values.applicant}
                    onChange={(e) => update("applicant", e.target.value)}
                  />
                </label>
                <label>
                  연락처
                  <input
                    required
                    type="tel"
                    autoComplete="tel"
                    value={values.phone}
                    onChange={(e) =>
                      formattedChange(e, formatContactPhone, (v) =>
                        update("phone", v),
                      )
                    }
                    onKeyDown={(e) =>
                      formattedDelete(e, formatContactPhone, (v) =>
                        update("phone", v),
                      )
                    }
                    placeholder="010-0000-0000"
                  />
                </label>
                <label>
                  신청 계정
                  <input readOnly value={email} aria-label="신청 계정" />
                  <small>현재 로그인한 계정으로 신청합니다.</small>
                </label>
                <label>
                  생년월일 <small>(선택)</small>
                  <input
                    type="date"
                    min="1900-01-01"
                    max={new Date().toISOString().slice(0, 10)}
                    value={values.birth}
                    onChange={(e) => update("birth", e.target.value)}
                  />
                  <small>본인·면허 자료 대조를 위한 선택 정보입니다.</small>
                </label>
              </div>
              {values.birth && (
                <label className="claimConsent">
                  <input
                    type="checkbox"
                    checked={birthConsent}
                    onChange={(e) => setBirthConsent(e.target.checked)}
                  />
                  생년월일 수집·대조에 동의합니다 (선택)
                </label>
              )}
            </fieldset>
            <fieldset disabled={busy || uploading}>
              <legend>02 · 약국과 자격 정보</legend>
              <div className="claimFormGrid">
                <label>
                  약국명
                  <input
                    required
                    maxLength={120}
                    value={values.name}
                    onChange={(e) => update("name", e.target.value)}
                  />
                </label>
                <label>
                  약국 주소
                  <input
                    required
                    maxLength={300}
                    value={values.address}
                    onChange={(e) => update("address", e.target.value)}
                  />
                </label>
                <label>
                  사업자등록번호
                  <input
                    required
                    inputMode="numeric"
                    value={values.business}
                    onChange={(e) =>
                      formattedChange(e, formatBusinessNumber, (v) =>
                        update("business", v),
                      )
                    }
                    onKeyDown={(e) =>
                      formattedDelete(e, formatBusinessNumber, (v) =>
                        update("business", v),
                      )
                    }
                    placeholder="숫자 10자리"
                  />
                </label>
                <label>
                  약사 면허번호
                  <input
                    required
                    inputMode="numeric"
                    maxLength={12}
                    value={values.license}
                    onChange={(e) =>
                      update("license", e.target.value.replace(/\D/g, ""))
                    }
                    placeholder="면허에 기재된 번호"
                  />
                </label>
              </div>
              <p className="claimHint">
                번호 제출만으로 자격이 확인되지는 않습니다. 진위·본인·소속은
                검토 후 결정됩니다.
              </p>
            </fieldset>
            <fieldset disabled={busy || uploading}>
              <legend>03 · 증빙과 수집 동의</legend>
              <p className="claimHint">
                가입 검토·보완 연락을 위해 이름·계정
                이메일·연락처·사업자/면허번호와 증빙을 받습니다. 정보는 관리자
                검토에만 사용하고 계정 탈퇴 시 삭제합니다.
              </p>
              <label className="claimConsent">
                <input
                  type="checkbox"
                  checked={consent}
                  onChange={(e) => setConsent(e.target.checked)}
                />
                신청 검토·연락을 위한 필수 정보 수집에 동의합니다
              </label>
              <div className="claimFormGrid">
                <label className="claimUpload">
                  약사 면허 증빙
                  <input
                    aria-label="약사 면허 증빙"
                    type="file"
                    accept="image/jpeg,image/png,application/pdf"
                    disabled={!consent || !onUpload}
                    onChange={(e) =>
                      void attach(e.target.files?.[0], "license")
                    }
                  />
                  <small>
                    {filenames.license ||
                      (!consent
                        ? "위 수집 동의 후 첨부할 수 있어요."
                        : "JPG·PNG·PDF / 5MB 이하")}
                  </small>
                </label>
                <label className="claimUpload">
                  사업자·약국 소속 증빙
                  <input
                    aria-label="사업자·약국 소속 증빙"
                    type="file"
                    accept="image/jpeg,image/png,application/pdf"
                    disabled={!consent || !onUpload}
                    onChange={(e) =>
                      void attach(e.target.files?.[0], "affiliation")
                    }
                  />
                  <small>
                    {filenames.affiliation ||
                      (!consent
                        ? "위 수집 동의 후 첨부할 수 있어요."
                        : "개설등록증·사업자등록증·재직 증빙 등")}
                  </small>
                </label>
              </div>
              <p className="claimHint">
                이름·면허종별·번호·발급 정보는 남기고 주민등록번호·집 주소 등
                불필요한 정보는 가려 주세요.
              </p>
              <label>
                신청 메모 <small>(선택)</small>
                <textarea
                  maxLength={500}
                  value={values.note}
                  onChange={(e) => update("note", e.target.value)}
                />
              </label>
            </fieldset>
            {(error || uploadError) && (
              <p className="portalAlert errorAlert" role="alert">
                {error || uploadError}
              </p>
            )}
            {uploading && <p role="status">증빙 첨부 중…</p>}
            <div className="claimSubmit">
              <p>
                {supplement
                  ? "보완 제출 후 관리자가 다시 검토합니다."
                  : "관리자 승인 전에는 문의 수신 권한이 부여되지 않습니다."}
              </p>
              <button
                type="submit"
                className="button primaryButton"
                disabled={!ready || busy || uploading || draftLoading}
              >
                {busy
                  ? "제출 중…"
                  : supplement
                    ? reviewNote
                      ? "수정 후 다시 제출"
                      : "자료 보완 제출"
                    : "가입 검토 신청"}
              </button>
            </div>
          </form>
        </section>
      }
    </LocalizedContent>
  );
}
