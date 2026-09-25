import { lazy, Suspense, useEffect, useRef, useState } from 'react';
import { RoadLoader } from './components/RoadLoader';
import { IntroPage } from './pages/IntroPage';
import { PatientWebPage } from './pages/PatientWebPage';
import { DeleteAccountPage } from './pages/DeleteAccountPage';

const PharmacyPortalPage = lazy(async () => {
  const module = await import('./pages/PharmacyPortalPage');
  return { default: module.PharmacyPortalPage };
});

type Route = 'intro' | 'web' | 'pharmacy' | 'delete-account';

function routeFromHash(): Route {
  if (window.location.hash.startsWith('#/delete-account')) return 'delete-account';
  if (window.location.hash.startsWith('#/pharmacy')) return 'pharmacy';
  if (window.location.hash.startsWith('#/web')) return 'web';
  return 'intro';
}

const titles: Record<Route, string> = {
  intro: 'YakRi | 약 찾는 길을 잇다',
  web: 'YakRi 웹',
  pharmacy: '약국포털',
  'delete-account': 'YakRi 계정 삭제',
};

export function App() {
  const [route, setRoute] = useState<Route>(routeFromHash);
  const [displayedRoute, setDisplayedRoute] = useState<Route>(routeFromHash);
  const [transitionState, setTransitionState] = useState<'idle' | 'leaving' | 'entering'>('idle');
  const displayedRouteRef = useRef<Route>(routeFromHash());
  const exitTimer = useRef<number | undefined>(undefined);
  const enterTimer = useRef<number | undefined>(undefined);
  const routeStageRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const handleRoute = () => setRoute(routeFromHash());
    window.addEventListener('hashchange', handleRoute);
    return () => window.removeEventListener('hashchange', handleRoute);
  }, []);

  useEffect(() => {
    document.title = titles[displayedRoute];
  }, [displayedRoute]);

  useEffect(() => {
    const sections = routeStageRef.current?.querySelectorAll<HTMLElement>('.scrollReveal, .introRevealItem');
    if (!sections?.length) return;
    if (!('IntersectionObserver' in window) || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;

    const observer = new IntersectionObserver((entries) => {
      for (const entry of entries) {
        if (!entry.isIntersecting) continue;
        entry.target.setAttribute('data-reveal', 'visible');
        observer.unobserve(entry.target);
      }
    }, { threshold: 0.12, rootMargin: '0px 0px -48px 0px' });
    sections.forEach((section) => {
      section.setAttribute('data-reveal', 'pending');
      observer.observe(section);
    });
    return () => observer.disconnect();
  }, [displayedRoute]);

  useEffect(() => {
    if (route === displayedRouteRef.current) return;

    window.clearTimeout(exitTimer.current);
    window.clearTimeout(enterTimer.current);
    setTransitionState('leaving');

    exitTimer.current = window.setTimeout(() => {
      displayedRouteRef.current = route;
      setDisplayedRoute(route);
      document.title = titles[route];
      window.scrollTo({ top: 0, behavior: 'auto' });
      setTransitionState('entering');

      enterTimer.current = window.setTimeout(() => {
        setTransitionState('idle');
      }, 420);
    }, 170);

    return () => {
      window.clearTimeout(exitTimer.current);
      window.clearTimeout(enterTimer.current);
    };
  }, [route]);

  return (
    <div className={`siteShell${displayedRoute === 'intro' ? ' siteShellIntro' : ''}`}>
      <Header activeRoute={displayedRoute} />
      <div ref={routeStageRef} className={`routeStage route-${transitionState}`}>
        {displayedRoute === 'intro' && <IntroPage />}
        {displayedRoute === 'web' && <PatientWebPage />}
        {displayedRoute === 'delete-account' && <DeleteAccountPage />}
        {displayedRoute === 'pharmacy' && (
          <Suspense fallback={<PortalLoadingState />}>
            <PharmacyPortalPage />
          </Suspense>
        )}
      </div>
      <Footer />
    </div>
  );
}

function PortalLoadingState() {
  return (
    <main className="portalPage contentWidth">
      <section className="portalState" aria-live="polite" aria-busy="true">
        <RoadLoader />
        <h1>약국포털을 불러오는 중이에요</h1>
      </section>
    </main>
  );
}

function Header({ activeRoute }: { activeRoute: Route }) {
  return (
    <header className="siteHeader">
      <a className="brand" href="#/" aria-label="YakRi 소개로 이동">
        <BrandMark />
        <span>YakRi</span>
      </a>
      <nav aria-label="주요 메뉴">
        <a className={activeRoute === 'intro' ? 'active' : ''} href="#/">서비스 소개</a>
        <a className={activeRoute === 'web' ? 'active' : ''} href="#/web">웹으로 찾기</a>
        <a className={activeRoute === 'pharmacy' ? 'active' : ''} href="#/pharmacy">약국포털</a>
      </nav>
    </header>
  );
}

function BrandMark() {
  return (
    <img
      className="brandMark"
      src="/yakri-brandmark.png"
      width="48"
      height="48"
      alt="YakRi 캡슐 도로 로고"
    />
  );
}

function Footer() {
  return (
    <footer className="footer">
      <div><strong>YakRi</strong><p>약을 추천하는 서비스가 아닌, 약국 방문 전 확인을 돕는 연결 서비스입니다.</p></div>
      <div className="footerLinks">
        <p>최종 조제와 대체조제 판단은 현장 약사에게 있습니다.</p>
        <a href="#/delete-account">계정 및 데이터 삭제</a>
      </div>
    </footer>
  );
}
