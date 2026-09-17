import { useEffect, useState } from 'react';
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

  useEffect(() => {
    const handleRoute = () => setRoute(routeFromHash());
    window.addEventListener('hashchange', handleRoute);
    return () => window.removeEventListener('hashchange', handleRoute);
  }, []);

  useEffect(() => {
    document.title = titles[route];
    window.scrollTo({ top: 0, behavior: 'smooth' });
  }, [route]);

  return (
    <div className="siteShell">
      <Header activeRoute={route} />
      {route === 'intro' && <IntroPage />}
      {route === 'web' && <PatientWebPage />}
      {route === 'pharmacy' && <PharmacyPortalPage />}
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
    <svg className="brandMark" viewBox="0 0 48 48" role="img" aria-label="Yakri">
      <rect width="48" height="48" rx="14" fill="#061426" />
      <path d="M11 30.5c0-4.6 3.8-8.4 8.4-8.4h9.2a5.4 5.4 0 0 0 0-10.8h-3.2" fill="none" stroke="url(#brandGradient)" strokeLinecap="round" strokeWidth="7" />
      <path d="M37 17.5c0 4.6-3.8 8.4-8.4 8.4h-9.2a5.4 5.4 0 0 0 0 10.8h3.2" fill="none" stroke="url(#brandGradient)" strokeLinecap="round" strokeWidth="7" />
      <defs><linearGradient id="brandGradient" x1="9" y1="36" x2="39" y2="12"><stop stopColor="#32E3B1" /><stop offset="1" stopColor="#62D3FF" /></linearGradient></defs>
    </svg>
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

