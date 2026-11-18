import { LocalizedContent } from "../../features/localization/LocalizedContent";
import type { WebsiteLanguage } from "../../features/localization/websiteLanguage";
import { AccountMenuIcon, type AccountMenuIconName } from "./AccountMenuIcon";
import type { ReactNode } from "react";
import { useEffect, useMemo, useRef, useState } from "react";
import {
  createConfiguredPatientAccountRepository,
  type PatientAccount,
  type PatientAccountRepository,
} from "../../features/patient/patientAccountRepository";
import type { WebsiteThemeChoice } from "../../features/theme/websiteTheme";
import { withDeadline } from "../../services/supabaseClient";
export function SiteAccountMenu({
  repository,
  staffAccess = false,
  appearance,
  displayLanguage,
}: {
  repository?: PatientAccountRepository | null;
  staffAccess?: boolean;
  displayLanguage?: {
    language: WebsiteLanguage;
    choose: (language: WebsiteLanguage) => void;
  };
  appearance?: {
    choice: WebsiteThemeChoice;
    choose: (choice: WebsiteThemeChoice) => void;
  };
}) {
  const configured = useMemo(
    () =>
      repository === undefined
        ? createConfiguredPatientAccountRepository()
        : null,
    [repository],
  );
  const repo = repository === undefined ? configured : repository;
  const [user, setUser] = useState<PatientAccount | null>(null),
    [role, setRole] = useState<"admin" | "pharmacist" | "user">("user"),
    [busy, setBusy] = useState(false),
    [error, setError] = useState("");
  const [view, setView] = useState<"account" | "settings">("account");
  const settingsHeading = useRef<HTMLHeadingElement>(null),
    settingsButton = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    if (view === "settings") settingsHeading.current?.focus();
  }, [view]);
  const generation = useRef(0),
    identity = useRef<string | null>(null),
    menu = useRef<HTMLDetailsElement>(null);
  useEffect(() => {
    if (!repo) return;
    identity.current = null;
    let active = true;
    let timer: ReturnType<typeof setTimeout> | undefined;
    const receive = (next: PatientAccount | null) => {
      if (!active) return;
      setUser(next);
      if (identity.current === next?.id) return;
      identity.current = next?.id ?? null;
      const gen = ++generation.current;
      setRole("user");
      setError("");
      clearTimeout(timer);
      if (next && repo.landingRole) {
        timer = setTimeout(() => {
          void withDeadline(repo.landingRole!())
            .then((r) => {
              if (active && gen === generation.current) setRole(r);
            })
            .catch(() => {
              if (active && gen === generation.current) {
                setError("계정 권한을 다시 확인해 주세요.");
              }
            });
        }, 0);
      }
    };
    const off = repo.watchAuth(receive);
    void withDeadline(repo.currentUser())
      .then(receive)
      .catch(() => {
        if (active) setError("로그인 상태를 확인하지 못했어요.");
      });
    return () => {
      active = false;
      generation.current++;
      clearTimeout(timer);
      off();
    };
  }, [repo]);
  async function logout() {
    if (!repo || busy) return;
    setBusy(true);
    try {
      await withDeadline(repo.signOut());
      setUser(null);
      setRole("user");
      window.location.hash = "#/";
    } catch {
      setError("로그아웃을 완료하지 못했어요. 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  return (
    <LocalizedContent>
      {
        <details
          ref={menu}
          className="siteAccount"
          onKeyDown={(event) => {
            if (event.key === "Escape") {
              event.preventDefault();
              if (menu.current) {
                menu.current.open = false;
                menu.current.querySelector("summary")?.focus();
              }
              setView("account");
            }
          }}
          onClick={(event) => {
            if ((event.target as HTMLElement).closest("a") && menu.current) {
              menu.current.open = false;
              setView("account");
            }
          }}
        >
          <summary>
            <AccountMenuIcon name="user" />
            <span>내 정보 ▾</span>
          </summary>
          <div className="siteAccountPanel">
            {view === "settings" && appearance
              ? (
                <section
                  className="siteWebSettings"
                  aria-labelledby="site-web-settings-title"
                >
                  <button
                    type="button"
                    className="siteSettingsBack"
                    onClick={() => {
                      setView("account");
                      requestAnimationFrame(() =>
                        settingsButton.current?.focus()
                      );
                    }}
                  >
                    ← 내 정보로 돌아가기
                  </button>
                  <h2
                    id="site-web-settings-title"
                    ref={settingsHeading}
                    tabIndex={-1}
                  >
                    웹 화면 설정
                  </h2>
                  <p>이 브라우저에서 사용할 화면 모드를 선택하세요.</p>
                  <div
                    className="siteThemeChoices"
                    role="group"
                    aria-label="화면 테마"
                  >
                    {(
                      [
                        ["light", "화이트"],
                        ["dark", "다크"],
                        ["system", "기기 설정"],
                      ] as const
                    ).map(([value, label]) => (
                      <button
                        type="button"
                        className="siteThemeChoice"
                        key={value}
                        aria-pressed={appearance.choice === value}
                        onClick={() => appearance.choose(value)}
                      >
                        <AccountMenuIcon
                          name={value === "light"
                            ? "sun"
                            : value === "dark"
                            ? "moon"
                            : "monitor"}
                        />
                        <span>{label}</span>
                      </button>
                    ))}
                  </div>
                  {displayLanguage && (
                    <section
                      className="siteLanguageSettings"
                      aria-labelledby="brand-language-title"
                    >
                      <h3 id="brand-language-title">표시 언어 · Language</h3>
                      <div
                        className="siteLanguageChoices"
                        role="group"
                        aria-label="표시 언어"
                      >
                        <button
                          type="button"
                          className="siteThemeChoice"
                          lang="ko"
                          aria-pressed={displayLanguage.language === "ko"}
                          onClick={() => displayLanguage.choose("ko")}
                        >
                          한국어
                        </button>
                        <button
                          type="button"
                          className="siteThemeChoice"
                          lang="en"
                          aria-pressed={displayLanguage.language === "en"}
                          onClick={() => displayLanguage.choose("en")}
                        >
                          English
                        </button>
                      </div>
                      <p>
                        메뉴·입력·안내에 사용할 언어를 선택하세요. 공식 명칭과
                        약관 원문은 유지됩니다.
                      </p>
                    </section>
                  )}
                  <p className="siteSettingsNote">
                    선택한 화면 모드와 표시 언어는 다음 방문에도 유지됩니다.
                  </p>
                </section>
              )
              : (
                <>
                  <div className="siteAccountIdentity">
                    <span className="siteAccountAvatar">
                      <AccountMenuIcon name="user" />
                    </span>
                    <div>
                      <span className="siteAccountRole">
                        {user
                          ? role === "admin"
                            ? "운영자 / 관리자"
                            : role === "pharmacist"
                            ? "약국 담당자"
                            : "사용자 계정"
                          : "방문자"}
                      </span>
                      <p>
                        {user?.email ??
                          "로그인 전에도 화면 설정을 바꿀 수 있어요."}
                      </p>
                    </div>
                  </div>
                  {user
                    ? (
                      <>
                        <MenuGroup label="내 활동">
                          <MenuLink href="#/inbox" icon="inbox">
                            내가 보낸 문의
                          </MenuLink>
                          <MenuLink href="#/web?view=patient" icon="user">
                            사용자 검색 · 계정 설정
                          </MenuLink>
                        </MenuGroup>
                        <MenuGroup label="약국 업무">
                          <MenuLink href="#/pharmacy" icon="pharmacy">
                            내 약국 · 가입 신청
                          </MenuLink>
                          {role === "pharmacist" && (
                            <MenuLink href="#/pharmacy-workspace" icon="inbox">
                              약국 업무 · 받은 문의
                            </MenuLink>
                          )}
                          {role === "admin" && (
                            <MenuLink href="#/admin" icon="shield">
                              관리자 검토
                            </MenuLink>
                          )}
                        </MenuGroup>
                      </>
                    )
                    : (
                      <MenuGroup label="계정">
                        <MenuLink href="#/web?view=patient" icon="user">
                          로그인
                        </MenuLink>
                        <MenuLink href="#/pharmacy-workspace" icon="pharmacy">
                          {staffAccess ? "약국 업무" : "담당자 로그인"}
                        </MenuLink>
                      </MenuGroup>
                    )}
                  {appearance && (
                    <MenuGroup label="웹 환경">
                      <button
                        type="button"
                        ref={settingsButton}
                        className="siteSettingsEntry"
                        onClick={() => setView("settings")}
                      >
                        <AccountMenuIcon name="settings" />
                        <span>설정</span>
                        <span className="accountMenuChevron" aria-hidden="true">
                          ›
                        </span>
                      </button>
                    </MenuGroup>
                  )}
                  {user && (
                    <button
                      type="button"
                      className="siteAccountLogout"
                      onClick={() => void logout()}
                      disabled={busy}
                    >
                      <AccountMenuIcon name="logout" />
                      <span>{busy ? "로그아웃 중…" : "로그아웃"}</span>
                    </button>
                  )}
                </>
              )}
            {error && <p role="alert">{error}</p>}
          </div>
        </details>
      }
    </LocalizedContent>
  );
}

function MenuGroup({
  label,
  children,
}: {
  label: string;
  children: ReactNode;
}) {
  return (
    <LocalizedContent>
      {
        <section className="accountMenuGroup" aria-label={label}>
          <h2>{label}</h2>
          {children}
        </section>
      }
    </LocalizedContent>
  );
}
function MenuLink({
  href,
  icon,
  children,
}: {
  href: string;
  icon: AccountMenuIconName;
  children: ReactNode;
}) {
  return (
    <LocalizedContent>
      {
        <a className="accountMenuRow" href={href}>
          <AccountMenuIcon name={icon} />
          <span>{children}</span>
          <span className="accountMenuChevron" aria-hidden="true">
            ›
          </span>
        </a>
      }
    </LocalizedContent>
  );
}
