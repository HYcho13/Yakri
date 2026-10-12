import { LocalizedContent } from "../../features/localization/LocalizedContent";
import { useEffect, useMemo, useRef, useState, type ReactNode } from "react";
import {
  createConfiguredPatientAccountRepository,
  type PatientAccountRepository,
} from "../../features/patient/patientAccountRepository";
import { withDeadline } from "../../services/supabaseClient";
type HomeRepository = Pick<
  PatientAccountRepository,
  "currentUser" | "watchAuth" | "landingRole"
>;
const homes = {
  admin: "#/admin",
  pharmacist: "#/pharmacy-workspace",
  user: "#/nearby",
} as const;
export function RoleHomeLink({
  children,
  repository,
  brandName = "YakRi",
}: {
  children: ReactNode;
  brandName?: string;
  repository?: HomeRepository | null;
}) {
  const repo = useMemo(
    () =>
      repository === undefined
        ? createConfiguredPatientAccountRepository()
        : repository,
    [repository],
  );
  const [href, setHref] = useState("#/"),
    [error, setError] = useState(""),
    [busy, setBusy] = useState(false);
  const identity = useRef<string | null | undefined>(undefined);
  const epoch = useRef(0),
    alive = useRef(false),
    acting = useRef(false),
    request = useRef(0);
  async function resolveHome(announce = false) {
    const generation = epoch.current,
      run = ++request.current;
    try {
      const account = repo ? await withDeadline(repo.currentUser()) : null;
      if (
        !alive.current ||
        generation !== epoch.current ||
        run !== request.current
      )
        return null;
      let home = "#/";
      if (account) {
        if (!repo?.landingRole) throw new Error("missing_role_provider");
        const role = await withDeadline(repo.landingRole());
        if (!(role in homes)) throw new Error("unknown_role");
        home = homes[role];
      }
      if (
        !alive.current ||
        generation !== epoch.current ||
        run !== request.current
      )
        return null;
      setHref(home);
      setError("");
      return home;
    } catch {
      if (
        alive.current &&
        generation === epoch.current &&
        run === request.current &&
        announce
      )
        setError(
          "기본 화면을 확인하지 못했어요. 로고를 눌러 다시 시도해 주세요.",
        );
      return null;
    }
  }
  useEffect(() => {
    alive.current = true;
    let timer: ReturnType<typeof setTimeout> | undefined;
    identity.current = undefined;
    const off = repo?.watchAuth((user) => {
      const next = user?.id ?? null;
      if (identity.current === next) return;
      identity.current = next;
      epoch.current++;
      acting.current = false;
      setBusy(false);
      setHref("#/");
      setError("");
      clearTimeout(timer);
      // Keep asynchronous Auth/RPC work outside the SDK auth callback.
      timer = setTimeout(() => void resolveHome(), 0);
    });
    void resolveHome();
    return () => {
      alive.current = false;
      epoch.current++;
      request.current++;
      clearTimeout(timer);
      off?.();
    };
  }, [repo]);
  return (
    <LocalizedContent>
      {
        <span className="brandHome">
          <a
            className="brand"
            href={href}
            aria-label={
              href === "#/"
                ? `${brandName} 소개로 이동`
                : `${brandName} 내 기본 화면으로 이동`
            }
            aria-busy={busy}
            onClick={async (event) => {
              if (
                event.button !== 0 ||
                event.metaKey ||
                event.ctrlKey ||
                event.shiftKey ||
                event.altKey
              )
                return;
              event.preventDefault();
              if (acting.current) return;
              acting.current = true;
              setBusy(true);
              const generation = epoch.current,
                home = await resolveHome(true);
              if (alive.current && generation === epoch.current) {
                if (home) window.location.hash = home;
                acting.current = false;
                setBusy(false);
              }
            }}
          >
            {children}
          </a>
          {error && (
            <span className="brandHomeError" role="alert">
              {error}
            </span>
          )}
        </span>
      }
    </LocalizedContent>
  );
}
