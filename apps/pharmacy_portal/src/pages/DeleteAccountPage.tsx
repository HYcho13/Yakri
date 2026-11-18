import { LocalizedContent } from "../features/localization/LocalizedContent";
import { PasswordField } from "../components/forms/PasswordField";
import { type FormEvent, useState } from "react";
import {
  AccountDeletionError,
  type AccountDeletionRepository,
  createAccountDeletionRepository,
} from "../features/account/accountDeletionRepository";

const confirmationPhrase = "계정 삭제";

export function DeleteAccountPage({
  repository = createAccountDeletionRepository(),
}: {
  repository?: AccountDeletionRepository | null;
}) {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [confirmation, setConfirmation] = useState("");
  const [acknowledged, setAcknowledged] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [deleted, setDeleted] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [cleanupWarning, setCleanupWarning] = useState<string | null>(null);

  const canSubmit = repository !== null &&
    email.trim().length > 0 &&
    password.length > 0 &&
    confirmation === confirmationPhrase &&
    acknowledged &&
    !submitting;

  const submit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    if (!canSubmit || repository === null) return;

    setSubmitting(true);
    setError(null);
    try {
      await repository.deleteAccount(email.trim(), password);
      setPassword("");
      setDeleted(true);
    } catch (caught) {
      if (caught instanceof AccountDeletionError && caught.serverDeleted) {
        setPassword("");
        setCleanupWarning(caught.message);
        setDeleted(true);
        return;
      }
      setError(
        caught instanceof AccountDeletionError
          ? caught.message
          : "계정 삭제를 완료하지 못했어요. 잠시 후 다시 시도해 주세요.",
      );
    } finally {
      setSubmitting(false);
    }
  };

  if (deleted) {
    return (
      <LocalizedContent>
        {
          <main className="deleteAccountPage contentWidth">
            <section className="deleteAccountSuccess" aria-live="polite">
              <span aria-hidden="true">✓</span>
              <h1>계정과 서버 데이터를 삭제했어요</h1>
              {cleanupWarning && <p role="alert">{cleanupWarning}</p>}
              <p>
                모든 기기의 로그인 세션을 해제했습니다. 삭제한 계정과 연결
                데이터는 복구할 수 없습니다.
              </p>
              <a className="button primaryButton" href="#/">
                서비스 소개로 돌아가기
              </a>
            </section>
          </main>
        }
      </LocalizedContent>
    );
  }

  return (
    <LocalizedContent>
      {
        <main className="deleteAccountPage contentWidth">
          <header className="deleteAccountIntro">
            <span className="sectionLabel">ACCOUNT DELETION</span>
            <h1>YakRi 계정과 서버 데이터를 삭제합니다</h1>
            <p>앱을 다시 설치하지 않아도 여기에서 삭제를 요청할 수 있습니다.</p>
          </header>

          <div className="deleteAccountLayout">
            <section
              className="deleteAccountNotice"
              aria-labelledby="deletion-scope-title"
            >
              <h2 id="deletion-scope-title">삭제되는 정보</h2>
              <ul>
                <li>YakRi 로그인 계정과 프로필</li>
                <li>약관 동의 기록과 문의·응답 관련 데이터</li>
                <li>동기화에 동의해 서버에 저장한 복용약 목록</li>
                <li>방문 계획과 응답 신고 기록</li>
              </ul>
              <div className="localDataNotice">
                <strong>기기에만 저장된 복용약은 별도예요</strong>
                <p>
                  이 웹 페이지는 휴대전화 내부 데이터에 접근할 수 없습니다. 앱의
                  설정에서 먼저 지우거나 앱 데이터 삭제·앱 제거를 별도로 진행해
                  주세요.
                </p>
              </div>
              <p className="legalLine">
                열린 문의는 취소되며 모든 로그인 세션이 해제됩니다. 삭제 후에는
                복구할 수 없습니다.
              </p>
            </section>

            <section
              className="deleteAccountFormPanel"
              aria-labelledby="deletion-form-title"
            >
              <h2 id="deletion-form-title">본인 확인 후 영구 삭제</h2>
              <p>현재 YakRi 이메일 계정의 비밀번호를 다시 확인합니다.</p>
              {repository === null && (
                <div className="portalAlert errorAlert" role="alert">
                  삭제 서비스 연결 설정이 필요합니다. 고객지원에 문의해 주세요.
                </div>
              )}
              {error && (
                <div className="portalAlert errorAlert" role="alert">
                  {error}
                </div>
              )}
              <form className="deleteAccountForm" onSubmit={submit}>
                <label>
                  이메일
                  <input
                    type="email"
                    autoComplete="username"
                    value={email}
                    onChange={(event) => setEmail(event.target.value)}
                    required
                  />
                </label>
                <label>
                  비밀번호
                  <PasswordField
                    autoComplete="current-password"
                    value={password}
                    onChange={(event) => setPassword(event.target.value)}
                    required
                  />
                </label>
                <label>
                  확인 문구
                  <input
                    type="text"
                    autoComplete="off"
                    value={confirmation}
                    onChange={(event) => setConfirmation(event.target.value)}
                    placeholder={confirmationPhrase}
                    data-localize="off"
                    aria-describedby="confirmation-help"
                    required
                  />
                  <small id="confirmation-help">
                    계속하려면 “<span translate="no">{confirmationPhrase}</span>
                    ”를 정확히 입력하세요.
                  </small>
                </label>
                <label className="deletionAgreement">
                  <input
                    type="checkbox"
                    checked={acknowledged}
                    onChange={(event) => setAcknowledged(event.target.checked)}
                  />
                  <span>삭제 대상과 복구 불가 안내를 확인했습니다.</span>
                </label>
                <button
                  className="button dangerButton"
                  type="submit"
                  disabled={!canSubmit}
                >
                  {submitting
                    ? "계정을 삭제하는 중…"
                    : "내 계정과 서버 데이터 영구 삭제"}
                </button>
              </form>
            </section>
          </div>
        </main>
      }
    </LocalizedContent>
  );
}
