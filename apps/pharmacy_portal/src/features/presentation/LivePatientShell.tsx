import { type CSSProperties, type ReactNode, useEffect, useState } from "react";
import tokens from "../../../../../design/tokens/tokens.json";
import "./live-patient.css";

export function isLivePresentation(search = window.location.search) {
  return new URLSearchParams(search).get("presentation") === "live";
}

function NavigationIcon({ name }: { name: "search" | "inbox" | "account" }) {
  return (
    <svg
      width="22"
      height="22"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.8"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      {name === "search" ? (
        <>
          <circle cx="10.5" cy="10.5" r="6.5" />
          <path d="m16 16 4.5 4.5" />
        </>
      ) : name === "inbox" ? (
        <>
          <rect x="4" y="3" width="16" height="18" rx="3" />
          <path d="M8 8h8M8 12h8M8 16h5" />
        </>
      ) : (
        <>
          <circle cx="12" cy="8" r="4" />
          <path d="M4 21v-2a8 8 0 0 1 16 0v2" />
        </>
      )}
    </svg>
  );
}

/** Presentation changes appearance only; existing repositories own Auth and data. */
export function LivePatientShell({
  enabled,
  children,
}: {
  enabled: boolean;
  children: ReactNode;
}) {
  const [dark, setDark] = useState(false);
  const [hash, setHash] = useState(() => window.location.hash);
  useEffect(() => {
    if (!enabled) return;
    const theme = (event: MessageEvent) => {
      if (
        event.origin === window.location.origin &&
        event.source === window.parent &&
        event.data?.yakriPresentationTheme === true &&
        typeof event.data.dark === "boolean"
      )
        setDark(event.data.dark);
    };
    const route = () => setHash(window.location.hash);
    window.addEventListener("message", theme);
    if (window.parent !== window)
      window.parent.postMessage(
        { yakriPresentationReady: true },
        window.location.origin,
      );
    window.addEventListener("hashchange", route);
    return () => {
      window.removeEventListener("message", theme);
      window.removeEventListener("hashchange", route);
    };
  }, [enabled]);
  if (!enabled) return children;
  const palette = dark ? tokens.patientApp.dark : tokens.patientApp.light;
  const style = {
    "--canvas": palette.canvas,
    "--surface": palette.surface,
    "--surface-muted": palette.surfaceMuted,
    "--surface-accent": palette.mintSoft,
    "--surface-info": palette.mintSoft,
    "--surface-success": `color-mix(in srgb, ${palette.success} 10%, ${palette.surface})`,
    "--surface-danger": `color-mix(in srgb, ${palette.danger} 10%, ${palette.surface})`,
    "--text-primary": palette.textPrimary,
    "--muted": dark ? palette.onBandMuted : tokens.presentation.muted,
    "--text-faint": dark ? palette.onBandMuted : tokens.presentation.muted,
    "--border": palette.border,
    "--accent": palette.accent,
    "--accent-text": dark ? palette.accent : tokens.patientApp.brand.blueDeep,
    "--accent-deep": tokens.patientApp.brand.blueDeep,
    "--band": palette.band,
    "--on-band": tokens.patientApp.light.onFillStrong,
    "--success": palette.success,
    "--danger": palette.danger,
    "--r-md": `${tokens.patientApp.radius.md}px`,
    "--r-lg": `${tokens.patientApp.radius.card}px`,
    fontFamily: tokens.typography.primaryFamily,
  } as CSSProperties;
  function openAccount() {
    const details = document.querySelector<HTMLDetailsElement>(
      ".liveAccountDetails",
    );
    if (details) {
      details.open = true;
      details.querySelector("summary")?.focus();
      details.scrollIntoView?.({ block: "start" });
    } else window.location.hash = "#/web?view=patient&account=1";
  }
  return (
    <div
      className="livePatientApp"
      style={style}
      data-theme={dark ? "dark" : "light"}
    >
      <header className="livePatientAppBar">
        <a href="#/web?view=patient" aria-label="약리 약품 찾기로 이동">
          <img src="/yakri-app-symbol.svg" width="30" height="30" alt="" />
          <strong>약리</strong>
        </a>
        <span>환자 앱</span>
      </header>
      {children}
      <nav className="livePatientNavigation" aria-label="환자 앱 메뉴">
        <a
          href="#/web?view=patient"
          aria-current={hash.startsWith("#/web") ? "page" : undefined}
        >
          <NavigationIcon name="search" />
          약품 찾기
        </a>
        <a
          href="#/inbox"
          aria-current={hash.startsWith("#/inbox") ? "page" : undefined}
        >
          <NavigationIcon name="inbox" />내 문의
        </a>
        <button type="button" onClick={openAccount}>
          <NavigationIcon name="account" />내 계정
        </button>
      </nav>
    </div>
  );
}
