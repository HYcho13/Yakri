import { LocalizedContent } from "./features/localization/LocalizedContent";
import { translateUI } from "./features/localization/translateUI";
import {
  prefersReducedMotion,
  websiteMotion,
} from "./features/motion/websiteMotion";
import {
  useWebsiteLanguage,
  type WebsiteLanguage,
} from "./features/localization/websiteLanguage";
import { RoleHomeLink } from "./components/account/RoleHomeLink";
import {
  useWebsiteTheme,
  type WebsiteTheme,
  type WebsiteThemeChoice,
} from "./features/theme/websiteTheme";
import { SiteAccountMenu } from "./components/account/SiteAccountMenu";
import {
  lazy,
  Suspense,
  useEffect,
  useLayoutEffect,
  useRef,
  useState,
} from "react";
import { WellnessPage } from "./pages/WellnessPage";
import { ServiceHelpPanel } from "./features/help/ServiceHelpPanel";
import "./components/service-help-trigger.css";
import { RoadLoader } from "./components/RoadLoader";
import { StaffWorkspaceLoading } from "./components/StaffWorkspaceLoading";
import { IntroPage } from "./pages/IntroPage";
import { isAuthCallback } from "./features/patient/authCallback";
import {
  isLivePresentation,
  LivePatientShell,
} from "./features/presentation/LivePatientShell";

const EmailVerificationPage = lazy(async () => {
  const module = await import("./pages/EmailVerificationPage");
  return { default: module.EmailVerificationPage };
});
const DeleteAccountPage = lazy(async () => {
  const module = await import("./pages/DeleteAccountPage");
  return { default: module.DeleteAccountPage };
});
const LegalDocumentPage = lazy(async () => {
  const module = await import("./pages/LegalDocumentPage");
  return { default: module.LegalDocumentPage };
});

const PatientWebPage = lazy(async () => {
  const module = await import("./pages/PatientWebPage");
  return { default: module.PatientWebPage };
});

const StaffWorkspacePage = lazy(async () => {
  const module = await import("./pages/StaffWorkspacePage");
  return { default: module.StaffWorkspacePage };
});

const DemoInboxPage = lazy(async () => {
  const module = await import("./pages/DemoInboxPage");
  return { default: module.DemoInboxPage };
});

const DemoShowcasePage = lazy(async () => {
  const module = await import("./pages/DemoShowcasePage");
  return { default: module.DemoShowcasePage };
});

const PharmacyPortalPage = lazy(async () => {
  const module = await import("./pages/PharmacyPortalPage");
  return { default: module.PharmacyPortalPage };
});

const AdminReviewPage = lazy(async () => {
  const module = await import("./pages/AdminReviewPage");
  return { default: module.AdminReviewPage };
});

type Route =
  | "admin"
  | "email-verification"
  | "pharmacy-signup"
  | "pharmacy-workspace"
  | "demo-inbox"
  | "demo"
  | "intro"
  | "nearby"
  | "web"
  | "products"
  | "exam"
  | "skin-care"
  | "pharmacy"
  | "delete-account"
  | "terms"
  | "privacy";

function routeFromHash(): Route {
  if (window.location.hash === "#/products") return "products";
  if (window.location.hash === "#/exam") return "exam";
  if (window.location.hash === "#/skin-care") return "skin-care";
  if (window.location.hash === "#/admin") return "admin";
  if (window.location.hash === "#/pharmacy-signup") return "pharmacy-signup";
  if (window.location.hash === "#/pharmacy-workspace") {
    return "pharmacy-workspace";
  }
  if (
    window.location.hash === "#/inbox" ||
    window.location.hash === "#/demo-inbox"
  ) {
    return "demo-inbox";
  }
  if (
    window.location.hash === "#/demo" ||
    window.location.hash.startsWith("#/demo?")
  ) {
    return "demo";
  }
  if (window.location.hash === "#/legal/terms") return "terms";
  if (window.location.hash === "#/legal/privacy") return "privacy";
  if (window.location.hash.startsWith("#/delete-account")) {
    return "delete-account";
  }
  if (window.location.hash.startsWith("#/pharmacy")) return "pharmacy";
  if (window.location.hash.startsWith("#/nearby")) return "nearby";
  if (window.location.hash.startsWith("#/web")) return "web";
  if (window.location.hash === "#/") return "intro";
  if (isAuthCallback(window.location.search, window.location.hash)) {
    return "email-verification";
  }
  return "intro";
}

const titles: Record<Route, string> = {
  admin: "YakRi 운영자 · 약사 가입 검토",
  "email-verification": "YakRi 이메일 인증 확인",
  "pharmacy-signup": "YakRi 약국 담당자 회원가입",
  "pharmacy-workspace": "YakRi 약국 업무",
  "demo-inbox": "YakRi 문의 수신함",
  demo: "YakRi 통합 시연",
  intro: "YakRi | 약 찾는 길을 잇다",
  nearby: "YakRi 주변 약국 찾기",
  web: "YakRi 웹",
  products: "YakRi 생활케어 상품",
  exam: "YakRi 수험생",
  "skin-care": "YakRi 피부케어",
  pharmacy: "약국포털",
  "delete-account": "YakRi 계정 삭제",
  terms: "YakRi 서비스 이용약관",
  privacy: "YakRi 개인정보 처리방침",
};

export function App() {
  const websiteTheme = useWebsiteTheme();
  const websiteLanguage = useWebsiteLanguage();
  const [staffAccess, setStaffAccess] = useState(false);
  const [helpOpen, setHelpOpen] = useState(false);
  const [helpMode, setHelpMode] = useState<"modal" | "docked">("modal");
  const [route, setRoute] = useState<Route>(routeFromHash);
  const [displayedRoute, setDisplayedRoute] = useState<Route>(routeFromHash);
  const [transitionState, setTransitionState] = useState<
    "idle" | "leaving" | "entering"
  >("idle");
  const displayedRouteRef = useRef<Route>(routeFromHash());
  const exitTimer = useRef<number | undefined>(undefined);
  const enterTimer = useRef<number | undefined>(undefined);
  const routeStageRef = useRef<HTMLDivElement>(null);

  useLayoutEffect(() => {
    if (
      displayedRoute !== "pharmacy-workspace" &&
      displayedRoute !== "pharmacy-signup"
    ) return;
    const previous = window.history.scrollRestoration;
    window.history.scrollRestoration = "manual";
    const scrollStyle = document.documentElement.style;
    const previousBehavior = scrollStyle.scrollBehavior;
    scrollStyle.scrollBehavior = "auto";
    window.scrollTo({ top: 0, left: 0, behavior: "auto" });
    scrollStyle.scrollBehavior = previousBehavior;
    return () => {
      window.history.scrollRestoration = previous;
    };
  }, [displayedRoute]);
  useEffect(() => {
    setHelpOpen(false);
  }, [displayedRoute]);

  useEffect(() => {
    const handleRoute = () => setRoute(routeFromHash());
    window.addEventListener("hashchange", handleRoute);
    return () => window.removeEventListener("hashchange", handleRoute);
  }, []);

  useEffect(() => {
    document.title = translateUI(
      titles[displayedRoute],
      websiteLanguage.language,
    ).replaceAll("YakRi", websiteLanguage.brandName);
  }, [displayedRoute, websiteLanguage.brandName]);

  useEffect(() => {
    const sections = routeStageRef.current?.querySelectorAll<HTMLElement>(
      ".scrollReveal, .introRevealItem",
    );
    if (!sections?.length) return;
    if (
      !("IntersectionObserver" in window) ||
      window.matchMedia("(prefers-reduced-motion: reduce)").matches
    ) {
      return;
    }

    const observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (!entry.isIntersecting) continue;
          entry.target.setAttribute("data-reveal", "visible");
          observer.unobserve(entry.target);
        }
      },
      { threshold: 0.12, rootMargin: "0px 0px -48px 0px" },
    );
    sections.forEach((section) => {
      section.setAttribute("data-reveal", "pending");
      observer.observe(section);
    });
    return () => observer.disconnect();
  }, [displayedRoute]);

  useEffect(() => {
    window.clearTimeout(exitTimer.current);
    window.clearTimeout(enterTimer.current);
    if (route === displayedRouteRef.current) {
      setTransitionState("idle");
      return;
    }
    if (prefersReducedMotion()) {
      displayedRouteRef.current = route;
      setDisplayedRoute(route);
      setTransitionState("idle");
      window.scrollTo({ top: 0, behavior: "auto" });
      return;
    }
    setTransitionState("leaving");

    exitTimer.current = window.setTimeout(() => {
      displayedRouteRef.current = route;
      setDisplayedRoute(route);
      document.title = translateUI(
        titles[route],
        websiteLanguage.language,
      ).replaceAll("YakRi", websiteLanguage.brandName);
      window.scrollTo({ top: 0, behavior: "auto" });
      setTransitionState("entering");

      enterTimer.current = window.setTimeout(() => {
        setTransitionState("idle");
      }, websiteMotion.routeEnter);
    }, websiteMotion.routeExit);

    return () => {
      window.clearTimeout(exitTimer.current);
      window.clearTimeout(enterTimer.current);
    };
  }, [route]);

  return (
    <LocalizedContent>
      {
        <LivePatientShell enabled={isLivePresentation()}>
        <div
          className={`siteShell${
            displayedRoute === "intro" ? " siteShellIntro" : ""
          }${
            displayedRoute === "demo" && import.meta.env.VITE_YAKRI_FULL_SHOWCASE !== "false"
              ? " siteShellPresentation"
              : ""
          }`}
        >
          <Header
            activeRoute={displayedRoute}
            staffAccess={staffAccess}
            websiteTheme={websiteTheme}
            websiteLanguage={websiteLanguage}
            helpOpen={helpOpen && helpMode === "modal"}
            onOpenHelp={() => {
              setHelpMode("modal");
              setHelpOpen(true);
            }}
          />
          {["intro", "web", "nearby", "demo-inbox", "products", "exam", "skin-care"].includes(displayedRoute) && (
            <button type="button" className="patientAssistantTrigger" aria-haspopup="dialog" aria-expanded={helpOpen && helpMode === "docked"}
              onClick={() => {
                setHelpMode("docked");
                setHelpOpen(!helpOpen || helpMode !== "docked");
              }}>
              <span aria-hidden="true">✦</span>
              {websiteLanguage.language === "en" ? "YakRi Guide" : "약리 길잡이"}
            </button>
          )}
          <ServiceHelpPanel
            open={helpOpen}
            mode={helpMode}
            onClose={() => setHelpOpen(false)}
            language={websiteLanguage.language}
          />
          <div
            ref={routeStageRef}
            className={`routeStage route-${transitionState}`}
          >
            {displayedRoute === "admin" && (
              <Suspense fallback={<PortalLoadingState />}>
                <AdminReviewPage />
              </Suspense>
            )}
            {displayedRoute === "email-verification" && (
              <Suspense fallback={<PortalLoadingState />}>
                <EmailVerificationPage />
              </Suspense>
            )}
            {displayedRoute === "intro" && <IntroPage />}
            {(displayedRoute === "products" || displayedRoute === "exam" ||
              displayedRoute === "skin-care") && (
              <WellnessPage track={displayedRoute === "exam" ? "exam" :
                displayedRoute === "skin-care" ? "skin" : undefined} />
            )}
            {displayedRoute === "pharmacy-signup" && (
              <Suspense fallback={<StaffWorkspaceLoading />}>
                <StaffWorkspacePage
                  initialMode="signup"
                  onAccessChange={setStaffAccess}
                />
              </Suspense>
            )}
            {displayedRoute === "pharmacy-workspace" && (
              <Suspense fallback={<StaffWorkspaceLoading />}>
                <StaffWorkspacePage onAccessChange={setStaffAccess} />
              </Suspense>
            )}
            {displayedRoute === "demo-inbox" && (
              <Suspense fallback={<PortalLoadingState />}>
                <DemoInboxPage />
              </Suspense>
            )}
            {displayedRoute === "demo" && (
              <Suspense fallback={<PortalLoadingState />}>
                <DemoShowcasePage />
              </Suspense>
            )}
            {(displayedRoute === "nearby" || displayedRoute === "web") && (
              <Suspense fallback={<PortalLoadingState />}>
                <PatientWebPage nearbyOnly={displayedRoute === "nearby"} />
              </Suspense>
            )}
            {displayedRoute === "delete-account" && (
              <Suspense fallback={<PortalLoadingState />}>
                <DeleteAccountPage />
              </Suspense>
            )}
            {(displayedRoute === "terms" || displayedRoute === "privacy") && (
              <Suspense fallback={<PortalLoadingState />}>
                <LegalDocumentPage document={displayedRoute} />
              </Suspense>
            )}
            {displayedRoute === "pharmacy" && (
              <Suspense fallback={<PortalLoadingState />}>
                <PharmacyPortalPage />
              </Suspense>
            )}
          </div>
          <Footer brandName={websiteLanguage.brandName} />
        </div>
        </LivePatientShell>
      }
    </LocalizedContent>
  );
}

function PortalLoadingState() {
  return (
    <LocalizedContent>
      {
        <main className="portalPage contentWidth">
          <section className="portalState" aria-live="polite" aria-busy="true">
            <RoadLoader />
            <h1>약국포털을 불러오는 중이에요</h1>
          </section>
        </main>
      }
    </LocalizedContent>
  );
}

function Header({
  activeRoute,
  staffAccess,
  websiteTheme,
  websiteLanguage,
  helpOpen,
  onOpenHelp,
}: {
  activeRoute: Route;
  staffAccess: boolean;
  helpOpen: boolean;
  onOpenHelp: () => void;
  websiteLanguage: {
    language: WebsiteLanguage;
    brandName: string;
    choose: (language: WebsiteLanguage) => void;
  };
  websiteTheme: {
    choice: WebsiteThemeChoice;
    theme: WebsiteTheme;
    choose: (choice: WebsiteThemeChoice) => void;
  };
}) {
  return (
    <LocalizedContent>
      {
        <header className="siteHeader">
          <RoleHomeLink brandName={websiteLanguage.brandName}>
            <BrandMark
              theme={websiteTheme.theme}
              brandName={websiteLanguage.brandName}
            />
          </RoleHomeLink>
          <nav aria-label="주요 메뉴">
            <a className={activeRoute === "intro" ? "active" : ""} href="#/">
              서비스 소개
            </a>
            <a
              className={activeRoute === "web" || activeRoute === "nearby"
                ? "active"
                : ""}
              href="#/web?view=patient"
            >
              웹으로 찾기
            </a>
            <a
              className={activeRoute === "pharmacy" ? "active" : ""}
              href="#/pharmacy"
            >
              약국포털
            </a>
            <a
              className={activeRoute === "demo-inbox" ? "active" : ""}
              href="#/inbox"
            >
              내 문의
            </a>
            <a href="#/products" className={activeRoute === "products" || activeRoute === "exam" || activeRoute === "skin-care" ? "active" : ""}>
              {websiteLanguage.language === "en" ? "Wellness" : "생활케어"}
            </a>
            <a
              className={activeRoute === "demo" ? "active" : ""}
              href="#/demo"
            >
              {websiteLanguage.language === "en" ? "Demo" : "시연"}
            </a>
            <SiteAccountMenu
              staffAccess={staffAccess}
              appearance={websiteTheme}
              displayLanguage={websiteLanguage}
            />
            <button
              type="button"
              className="serviceHelpTrigger"
              aria-label={translateUI(
                "서비스 이용 도움말",
                websiteLanguage.language,
              )}
              aria-haspopup="dialog"
              aria-expanded={helpOpen}
              onClick={onOpenHelp}
            >
              <svg
                width="20"
                height="20"
                viewBox="0 0 24 24"
                fill="none"
                aria-hidden="true"
              >
                <circle
                  cx="12"
                  cy="12"
                  r="9"
                  stroke="currentColor"
                  strokeWidth="1.6"
                />
                <path
                  d="M9.5 9a2.5 2.5 0 0 1 5 0c0 2-2.5 2-2.5 4M12 16.5v.1"
                  stroke="currentColor"
                  strokeWidth="1.8"
                  strokeLinecap="round"
                />
              </svg>
              <span>{translateUI("도움말", websiteLanguage.language)}</span>
            </button>
          </nav>
        </header>
      }
    </LocalizedContent>
  );
}

function BrandMark({
  theme,
  brandName,
}: {
  theme: WebsiteTheme;
  brandName: string;
}) {
  return (
    <LocalizedContent>
      {
        <span className="brandMarkPicture">
          <img
            className="brandMark"
            src={`/yakri-brandmark-${theme}.png`}
            width="48"
            height="48"
            alt={`${brandName} 캡슐 도로 로고`}
          />
        </span>
      }
    </LocalizedContent>
  );
}

function Footer({ brandName }: { brandName: string }) {
  return (
    <LocalizedContent>
      {
        <footer className="footer">
          <div>
            <strong>{brandName}</strong>
            <p>
              약을 추천하는 서비스가 아닌, 약국 방문 전 확인을 돕는 연결
              서비스입니다.
            </p>
          </div>
          <div className="footerLinks">
            <p>최종 조제와 대체조제 판단은 현장 약사에게 있습니다.</p>
            <a href="#/delete-account">계정 및 데이터 삭제</a>
            <a href="#/admin">운영자 / 관리자 로그인</a>
          </div>
        </footer>
      }
    </LocalizedContent>
  );
}
