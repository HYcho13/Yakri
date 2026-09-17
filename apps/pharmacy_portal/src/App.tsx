import { useEffect, useRef, useState } from 'react';
import { IntroPage } from './pages/IntroPage';
import { PatientWebPage } from './pages/PatientWebPage';
import { PharmacyPortalPage } from './pages/PharmacyPortalPage';

type Route = 'intro' | 'web' | 'pharmacy';

function routeFromHash(): Route {
  if (window.location.hash.startsWith('#/pharmacy')) return 'pharmacy';
  if (window.location.hash.startsWith('#/web')) return 'web';
  return 'intro';
}

const titles: Record<Route, string> = {
  intro: 'Yakri | 약 찾는 길을 잇다',
  web: 'Yakri 웹',
  pharmacy: '약국포털',
};

export function App() {
  const [route, setRoute] = useState<Route>(routeFromHash);
  const [displayedRoute, setDisplayedRoute] = useState<Route>(routeFromHash);
  const [transitionState, setTransitionState] = useState<'idle' | 'leaving' | 'entering'>('idle');
  const displayedRouteRef = useRef<Route>(routeFromHash());
  const exitTimer = useRef<number | undefined>(undefined);
  const enterTimer = useRef<number | undefined>(undefined);

  useEffect(() => {
    const handleRoute = () => setRoute(routeFromHash());
    window.addEventListener('hashchange', handleRoute);
    return () => window.removeEventListener('hashchange', handleRoute);
  }, []);

  useEffect(() => {
    document.title = titles[displayedRoute];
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
    <div className="siteShell">
      <Header activeRoute={displayedRoute} />
      <div className={`routeStage route-${transitionState}`}>
        {displayedRoute === 'intro' && <IntroPage />}
        {displayedRoute === 'web' && <PatientWebPage />}
        {displayedRoute === 'pharmacy' && <PharmacyPortalPage />}
      </div>
      <Footer />
    </div>
  );
}

function Header({ activeRoute }: { activeRoute: Route }) {
  return (
    <header className="siteHeader">
      <a className="brand" href="#/" aria-label="Yakri 소개로 이동">
        <BrandMark />
        <span>Yakri</span>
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
      alt="Yakri 캡슐 도로 로고"
    />
  );
}

function Footer() {
  return (
    <footer className="footer">
      <div><strong>Yakri</strong><p>약을 추천하는 서비스가 아닌, 약국 방문 전 확인을 돕는 연결 서비스입니다.</p></div>
      <p>최종 조제와 대체조제 판단은 현장 약사에게 있습니다.</p>
    </footer>
  );
}
