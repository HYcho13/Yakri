import { LocalizedContent } from "../localization/LocalizedContent";
import { PasswordField } from "../../components/forms/PasswordField";
import { isExplicitPatientView } from "./patientViewMode";
import { type FormEvent, useEffect, useRef, useState } from "react";
import type {
  AccountMedicine,
  PatientAccount,
  PatientAccountRepository,
} from "./patientAccountRepository";

export function PatientAccountPanel({
  repository,
  onSearchAccessChange,
  initialMessage = "",
  compact = false,
}: {
  repository: PatientAccountRepository;
  onSearchAccessChange?: (accountId: string | null) => void;
  initialMessage?: string;
  compact?: boolean;
}) {
  const authIdentity = useRef<string | null | undefined>(undefined);
  const [user, setUser] = useState<PatientAccount | null>(null);
  const [loading, setLoading] = useState(true);
  const [mode, setMode] = useState<"login" | "signup">("login");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [termsAccepted, setTermsAccepted] = useState(false);
  const [privacyAccepted, setPrivacyAccepted] = useState(false);
  const [acceptedAccountId, setAcceptedAccountId] = useState<string | null>(
    null,
  );
  const requiredAccepted = !!user && acceptedAccountId === user.id;
  const [roleReady, setRoleReady] = useState(false);
  const [agreementStatus, setAgreementStatus] = useState<
    "checking" | "ready" | "error"
  >("checking");
  const [agreementRetry, setAgreementRetry] = useState(0);
  const [healthAccepted, setHealthAccepted] = useState(false);
  const [displayName, setDisplayName] = useState("");
  const [medicines, setMedicines] = useState<AccountMedicine[]>([]);
  const [syncEnabled, setSyncEnabled] = useState(false);
  const [medicineName, setMedicineName] = useState("");
  const [medicineStrength, setMedicineStrength] = useState("");
  const [medicineForm, setMedicineForm] = useState("");
  const [confirmDisable, setConfirmDisable] = useState(false);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState(initialMessage);
  const [resendWait, setResendWait] = useState(0);

  useEffect(() => {
    if (resendWait <= 0) return;
    const timer = window.setTimeout(
      () => setResendWait((value) => value - 1),
      1000,
    );
    return () => window.clearTimeout(timer);
  }, [resendWait]);

  async function resendConfirmation() {
    if (busy || resendWait > 0) return;
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim())) {
      setMessage("가입할 때 사용한 이메일을 먼저 입력해 주세요.");
      return;
    }
    setBusy(true);
    try {
      await repository.resendConfirmation(email);
      setResendWait(60);
      setMessage(
        "인증이 필요한 계정이면 새 메일이 발송돼요. 가장 최근 메일의 링크를 열어 주세요. 이미 인증했다면 로그인해 주세요.",
      );
    } catch {
      setMessage(
        "인증 메일을 다시 보내지 못했어요. 잠시 후 다시 시도해 주세요.",
      );
    } finally {
      setBusy(false);
    }
  }

  useEffect(() => {
    let active = true;
    let authRevision = 0;
    setLoading(true);
    const unsubscribe = repository.watchAuth((current) => {
      authRevision += 1;
      if (active) {
        if (authIdentity.current !== (current?.id ?? null)) setPassword("");
        authIdentity.current = current?.id ?? null;
        setUser(current);
        setLoading(false);
      }
    });
    repository
      .currentUser()
      .then((current) => {
        if (active && authRevision === 0) {
          authIdentity.current = current?.id ?? null;
          setUser(current);
        }
      })
      .catch(() => {
        if (active && authRevision === 0) {
          setMessage("계정 상태를 확인하지 못했어요. 다시 열어 주세요.");
        }
      })
      .finally(() => {
        if (active && authRevision === 0) setLoading(false);
      });
    return () => {
      active = false;
      unsubscribe();
    };
  }, [repository]);

  useEffect(() => {
    let active = true;
    setRoleReady(false);
    if (!user) return;
    const id = user.id;
    if (!repository.landingRole) {
      setRoleReady(true);
      return;
    }
    repository
      .landingRole()
      .then((role) => {
        if (!active) return;
        // Explicit navigation to search is a presentation choice only; server
        // authorization and required consent remain unchanged.
        const explicitSearch = new URLSearchParams(
          window.location.hash.split("?")[1] ?? "",
        ).get("view") === "patient";
        if (!explicitSearch && !isExplicitPatientView(id) && role !== "user") {
          window.location.hash = role === "admin"
            ? "#/admin"
            : "#/pharmacy-workspace";
        } else setRoleReady(true);
      })
      .catch(() => {
        if (active) {
          setMessage(
            "계정 역할을 확인하지 못했어요. 새로고침 후 다시 확인해 주세요.",
          );
        }
      });
    return () => {
      active = false;
    };
  }, [repository, user?.id]);

  useEffect(() => {
    onSearchAccessChange?.(
      !loading && roleReady && requiredAccepted ? user!.id : null,
    );
  }, [loading, roleReady, requiredAccepted, user?.id, onSearchAccessChange]);

  useEffect(() => {
    let active = true;
    setAcceptedAccountId(null);
    setTermsAccepted(false);
    setPrivacyAccepted(false);
    setAgreementStatus("checking");
    if (!user) return;
    const accountId = user.id;
    repository
      .hasRequiredAgreements()
      .then((accepted) => {
        if (!active) return;
        setAcceptedAccountId(accepted ? accountId : null);
        setAgreementStatus("ready");
      })
      .catch(() => {
        if (active) setAgreementStatus("error");
      });
    return () => {
      active = false;
    };
  }, [repository, user?.id, agreementRetry]);

  useEffect(() => {
    if (!user) {
      setDisplayName("");
      setMedicines([]);
      setSyncEnabled(false);
      return;
    }
    let active = true;
    Promise.all([
      repository.displayName(),
      repository.hasMedicationSyncConsent(),
    ])
      .then(async ([name, enabled]) => {
        const saved = enabled ? await repository.listMedicines() : [];
        if (!active) return;
        setDisplayName(name);
        setSyncEnabled(enabled);
        setMedicines(saved);
      })
      .catch(() => {
        if (active) {
          setMessage(
            "회원정보를 불러오지 못했어요. 새로고침 후 다시 시도해 주세요.",
          );
        }
      });
    return () => {
      active = false;
    };
  }, [repository, user?.id]);

  async function submitAuth(event: FormEvent) {
    event.preventDefault();
    if (mode === "signup" && (!termsAccepted || !privacyAccepted)) {
      setMessage("필수 약관과 개인정보 처리방침에 동의해 주세요.");
      return;
    }
    setBusy(true);
    setMessage("");
    try {
      if (mode === "signup") {
        const result = await repository.signUp(email, password);
        if (result === "verify-email") {
          setMessage(
            "인증 메일을 보냈어요. 메일의 링크를 확인한 뒤 로그인해 주세요.",
          );
          setMode("login");
        } else {
          await repository.acceptRequiredAgreements();
          setUser(await repository.currentUser());
          setAgreementRetry((value) => value + 1);
        }
      } else {
        await repository.signIn(email, password);
        setUser(await repository.currentUser());
      }
      setPassword("");
    } catch (error) {
      const code =
        typeof error === "object" && error !== null && "code" in error
          ? error.code
          : undefined;
      if (mode === "login" && code === "invalid_credentials") {
        setMessage("이메일 또는 비밀번호가 일치하지 않습니다.");
      } else if (mode === "login" && code === "email_not_confirmed") {
        setMessage(
          "이메일 인증을 먼저 완료해 주세요. 필요하면 인증 메일을 다시 받을 수 있어요.",
        );
      } else {
        setMessage(
          "인증을 완료하지 못했어요. 입력 정보와 네트워크 연결을 확인해 주세요.",
        );
      }
    } finally {
      setBusy(false);
    }
  }

  async function acceptAgreements() {
    if (!termsAccepted || !privacyAccepted) return;
    setBusy(true);
    setMessage("");
    try {
      await repository.acceptRequiredAgreements();
      // Read back the persisted versions before opening search.
      setAgreementRetry((value) => value + 1);
    } catch {
      setMessage("동의 상태를 저장하지 못했어요. 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }

  async function saveName(event: FormEvent) {
    event.preventDefault();
    setBusy(true);
    setMessage("");
    try {
      await repository.updateDisplayName(displayName);
      setMessage("이름을 저장했어요. 앱에서도 같은 이름을 볼 수 있습니다.");
    } catch {
      setMessage("이름을 저장하지 못했어요. 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }

  async function enableSync() {
    if (!healthAccepted) return;
    setBusy(true);
    setMessage("");
    try {
      await repository.enableMedicationSync();
      setSyncEnabled(true);
      setMedicines(await repository.listMedicines());
    } catch {
      setMessage("동기화를 켜지 못했어요. 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }

  async function disableSync() {
    setBusy(true);
    setMessage("");
    try {
      await repository.disableMedicationSync();
      setSyncEnabled(false);
      setMedicines([]);
      setHealthAccepted(false);
      setConfirmDisable(false);
      setMessage("서버의 복용약 목록을 삭제하고 동기화를 껐어요.");
    } catch {
      setMessage("서버 목록을 삭제하지 못했어요. 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }

  async function addMedicine(event: FormEvent) {
    event.preventDefault();
    const name = medicineName.trim();
    if (!name || medicines.length >= 50) return;
    const next = [
      ...medicines,
      {
        id: globalThis.crypto?.randomUUID?.() ??
          `${Date.now()}-${Math.random()}`,
        displayName: name,
        strength: medicineStrength.trim() || null,
        dosageForm: medicineForm.trim() || null,
      },
    ];
    if (await saveMedicines(next)) {
      setMedicineName("");
      setMedicineStrength("");
      setMedicineForm("");
    }
  }

  async function saveMedicines(next: AccountMedicine[]) {
    setBusy(true);
    setMessage("");
    try {
      await repository.replaceMedicines(next);
      setMedicines(next);
      return true;
    } catch {
      setMessage("복용약 목록을 저장하지 못했어요. 다시 시도해 주세요.");
      return false;
    } finally {
      setBusy(false);
    }
  }

  return (
    <LocalizedContent>
      {
        <section
          className={`patientAccount${compact ? " patientAccountCompact" : ""}`}
          aria-labelledby="patient-account-title"
        >
          <div className="patientAccountIntro">
            <div>
              <small>YAKRI ACCOUNT</small>
              <h2 id="patient-account-title">
                {compact && !user
                  ? (mode === "signup" ? "계정 만들기" : "로그인")
                  : "내 계정"}
              </h2>
            </div>
            <p>웹과 앱에서 같은 계정으로 이어서 이용하세요.</p>
          </div>
          {message && (
            <p className="patientAccountMessage" role="status">
              {message}
            </p>
          )}
          {loading
            ? <p>계정 상태를 확인하고 있어요…</p>
            : !user
            ? (
              <div className="patientAccountGrid">
                <div className="patientAccountSummary">
                  <h3>{mode === "signup" ? "계정 만들기" : "로그인"}</h3>
                  <p>
                    이메일 계정 하나로 YakRi 앱과 웹의 회원정보를 확인할 수
                    있어요.
                  </p>
                  <button
                    type="button"
                    className="textLink"
                    onClick={() => {
                      setMode(mode === "login" ? "signup" : "login");
                      setMessage("");
                    }}
                  >
                    {mode === "login"
                      ? "처음이신가요? 회원가입"
                      : "이미 계정이 있나요? 로그인"}
                  </button>
                </div>
                <form className="patientAccountForm" onSubmit={submitAuth}>
                  <label htmlFor="patient-account-email">이메일</label>
                  <input
                    id="patient-account-email"
                    type="email"
                    required
                    autoComplete="email"
                    value={email}
                    onChange={(event) => setEmail(event.target.value)}
                  />
                  <label htmlFor="patient-account-password">비밀번호</label>
                  <PasswordField
                    id="patient-account-password"
                    required
                    minLength={8}
                    autoComplete={mode === "signup"
                      ? "new-password"
                      : "current-password"}
                    value={password}
                    onChange={(event) => setPassword(event.target.value)}
                  />
                  {mode === "signup" && (
                    <div className="patientAccountChecks">
                      <label>
                        <input
                          type="checkbox"
                          checked={termsAccepted}
                          onChange={(event) =>
                            setTermsAccepted(event.target.checked)}
                        />{" "}
                        <a
                          href={repository.legalUrl("terms")}
                          target="_blank"
                          rel="noopener noreferrer"
                        >
                          서비스 이용약관
                        </a>{" "}
                        동의 (필수)
                      </label>
                      <label>
                        <input
                          type="checkbox"
                          checked={privacyAccepted}
                          onChange={(event) =>
                            setPrivacyAccepted(event.target.checked)}
                        />{" "}
                        <a
                          href={repository.legalUrl("privacy")}
                          target="_blank"
                          rel="noopener noreferrer"
                        >
                          개인정보 처리방침
                        </a>{" "}
                        동의 (필수)
                      </label>
                    </div>
                  )}
                  <button
                    className="button primaryButton"
                    type="submit"
                    disabled={busy}
                  >
                    {busy
                      ? "처리 중…"
                      : mode === "signup"
                      ? "계정 만들기"
                      : "로그인"}
                  </button>
                  <button
                    className="smallButton patientAccountResend"
                    type="button"
                    disabled={busy || resendWait > 0}
                    onClick={resendConfirmation}
                  >
                    {resendWait > 0
                      ? `${resendWait}초 후 다시 받기`
                      : "인증 메일 다시 받기"}
                  </button>
                </form>
              </div>
            )
            : (
              <div className="patientAccountSignedIn">
                <div className="patientAccountIdentity">
                  <div>
                    <small>로그인 계정</small>
                    <strong>{user.email}</strong>
                  </div>
                  <button
                    className="smallButton"
                    type="button"
                    disabled={busy}
                    onClick={async () => {
                      try {
                        await repository.signOut();
                        setPassword("");
                        setUser(null);
                      } catch {
                        setMessage(
                          "로그아웃하지 못했어요. 다시 시도해 주세요.",
                        );
                      }
                    }}
                  >
                    로그아웃
                  </button>
                </div>
                <a className="patientAccountDeleteLink" href="#/delete-account">
                  계정과 서버 데이터 삭제
                </a>
                {agreementStatus === "checking" && (
                  <p role="status">필수 약관 동의 내역을 확인하고 있어요…</p>
                )}
                {agreementStatus === "error" && (
                  <div className="patientAccountConsent">
                    <p role="status">
                      동의 내역을 확인하지 못했어요. 확인이 완료되면 약품을
                      검색할 수 있어요.
                    </p>
                    <button
                      type="button"
                      className="smallButton"
                      onClick={() => setAgreementRetry((value) => value + 1)}
                    >
                      동의 내역 다시 확인
                    </button>
                  </div>
                )}
                {!requiredAccepted && agreementStatus === "ready" && (
                  <div className="patientAccountConsent">
                    <p>
                      약품을 검색하려면 서비스 이용약관과 개인정보 처리방침에
                      동의해 주세요.
                    </p>
                    <label>
                      <input
                        type="checkbox"
                        checked={termsAccepted}
                        onChange={(event) =>
                          setTermsAccepted(event.target.checked)}
                      />{" "}
                      <a
                        href={repository.legalUrl("terms")}
                        target="_blank"
                        rel="noopener noreferrer"
                      >
                        서비스 이용약관
                      </a>{" "}
                      동의 (필수)
                    </label>
                    <label>
                      <input
                        type="checkbox"
                        checked={privacyAccepted}
                        onChange={(event) =>
                          setPrivacyAccepted(event.target.checked)}
                      />{" "}
                      <a
                        href={repository.legalUrl("privacy")}
                        target="_blank"
                        rel="noopener noreferrer"
                      >
                        개인정보 처리방침
                      </a>{" "}
                      동의 (필수)
                    </label>
                    <button
                      type="button"
                      className="smallButton"
                      disabled={busy || !termsAccepted || !privacyAccepted}
                      onClick={acceptAgreements}
                    >
                      동의하고 계속
                    </button>
                  </div>
                )}
                {requiredAccepted && (
                  <>
                    <form className="patientAccountName" onSubmit={saveName}>
                      <label htmlFor="patient-display-name">닉네임</label>
                      <div>
                        <input
                          id="patient-display-name"
                          maxLength={40}
                          value={displayName}
                          onChange={(event) =>
                            setDisplayName(event.target.value)}
                          placeholder="닉네임 (선택)"
                        />
                        <button
                          type="submit"
                          className="smallButton"
                          disabled={busy}
                        >
                          저장
                        </button>
                      </div>
                    </form>
                    <div className="patientAccountMedication">
                      <h3>복용 중인 약</h3>
                      {!syncEnabled
                        ? (
                          <div className="patientAccountConsent">
                            <p>
                              동의하면 약품명·함량·제형을 내 계정에 저장해 웹과
                              앱에서 볼 수 있습니다. 약국에는 공유하지 않으며
                              언제든 동기화를 끄고 서버 목록을 삭제할 수 있어요.
                            </p>
                            <label>
                              <input
                                type="checkbox"
                                checked={healthAccepted}
                                onChange={(event) =>
                                  setHealthAccepted(event.target.checked)}
                              />{" "}
                              건강정보의 계정 저장·동기화에 동의합니다
                            </label>
                            <button
                              className="smallButton"
                              type="button"
                              disabled={!healthAccepted || busy}
                              onClick={enableSync}
                            >
                              동기화 켜기
                            </button>
                          </div>
                        )
                        : (
                          <>
                            <p>
                              이 계정의 목록이 앱에도 표시됩니다. 약국에는
                              전달되지 않습니다.
                            </p>
                            <ul className="patientMedicationList">
                              {medicines.map((medicine) => (
                                <li key={medicine.id}>
                                  <div>
                                    <strong translate="no">
                                      {medicine.displayName}
                                    </strong>
                                    <small>
                                      {[medicine.strength, medicine.dosageForm]
                                        .filter(Boolean)
                                        .join(" · ")}
                                    </small>
                                  </div>
                                  <button
                                    type="button"
                                    className="textLink"
                                    disabled={busy}
                                    onClick={() =>
                                      saveMedicines(
                                        medicines.filter(
                                          (item) =>
                                            item.id !== medicine.id,
                                        ),
                                      )}
                                    aria-label={`${medicine.displayName} 삭제`}
                                  >
                                    삭제
                                  </button>
                                </li>
                              ))}
                            </ul>
                            <form
                              className="patientAccountMedicineForm"
                              onSubmit={addMedicine}
                            >
                              <label htmlFor="patient-medicine-name">
                                약품명
                              </label>
                              <input
                                id="patient-medicine-name"
                                required
                                maxLength={120}
                                value={medicineName}
                                onChange={(event) =>
                                  setMedicineName(event.target.value)}
                              />
                              <label htmlFor="patient-medicine-strength">
                                함량 (선택)
                              </label>
                              <input
                                id="patient-medicine-strength"
                                maxLength={40}
                                value={medicineStrength}
                                onChange={(event) =>
                                  setMedicineStrength(event.target.value)}
                              />
                              <label htmlFor="patient-medicine-form">
                                제형 (선택)
                              </label>
                              <input
                                id="patient-medicine-form"
                                maxLength={40}
                                value={medicineForm}
                                onChange={(event) =>
                                  setMedicineForm(event.target.value)}
                              />
                              <button
                                type="submit"
                                className="smallButton"
                                disabled={busy || medicines.length >= 50}
                              >
                                약 추가
                              </button>
                            </form>
                            {confirmDisable
                              ? (
                                <div className="patientAccountDisable">
                                  <p>서버에 저장된 약 목록이 삭제됩니다.</p>
                                  <button
                                    type="button"
                                    className="smallButton"
                                    disabled={busy}
                                    onClick={disableSync}
                                  >
                                    삭제하고 동기화 끄기
                                  </button>
                                  <button
                                    type="button"
                                    className="textLink"
                                    onClick={() => setConfirmDisable(false)}
                                  >
                                    취소
                                  </button>
                                </div>
                              )
                              : (
                                <button
                                  type="button"
                                  className="textLink"
                                  onClick={() => setConfirmDisable(true)}
                                >
                                  동기화 끄기
                                </button>
                              )}
                          </>
                        )}
                    </div>
                  </>
                )}
              </div>
            )}
        </section>
      }
    </LocalizedContent>
  );
}
