import { FormEvent, useState } from 'react';

const pharmacies = [
  { name: '한길약국', distance: '420m', time: '응답 2분 전', status: '원처방약 있음', tone: 'positive' },
  { name: '늘봄온누리약국', distance: '760m', time: '응답 4분 전', status: '후보 상담 가능', tone: 'consult' },
  { name: '대림메디약국', distance: '1.1km', time: '응답 6분 전', status: '확인 필요', tone: 'neutral' },
];

export function PatientWebPage() {
  const [query, setQuery] = useState('');
  const [searched, setSearched] = useState(false);

  function submit(event: FormEvent) {
    event.preventDefault();
    if (query.trim()) setSearched(true);
  }

  return (
    <main className="appPage contentWidth">
      <section className="webIntro revealSection"><div><span className="sectionLabel">YAKRI WEB</span><h1>웹에서도 가까운 약국에 문의하세요.</h1><p>현재는 화면 흐름을 확인하는 프로토타입이며 실제 약국 재고와 연결되지 않습니다.</p></div><span className="prototypeBadge">PROTOTYPE</span></section>
      <div className="webLayout">
        <section className="searchPanel panelReveal">
          <div className="panelTitle"><span className="iconTile">⌕</span><div><small>직접 검색</small><h2>어떤 약을 찾고 있나요?</h2></div></div>
          <form className="searchForm" onSubmit={submit}>
            <label htmlFor="medicine">처방전에서 확인한 약품명</label>
            <div className="searchRow"><input id="medicine" value={query} onChange={(event) => { setQuery(event.target.value); setSearched(false); }} placeholder="예: 타이레놀정 500mg" /><button className="button primaryButton" type="submit">약국 찾기</button></div>
          </form>
          <button className="scanOption" type="button"><span>▣</span><div><strong>처방전으로 찾기</strong><small>앱에서 촬영하고 인식 결과를 직접 확인해요</small></div><b>앱 전용</b></button>
          <div className="privacyNote"><strong>개인정보 보호</strong><p>검색어와 대략적인 문의 반경만 사용합니다. 정확한 위치는 약국에 제공하지 않습니다.</p></div>
        </section>
        <section className="resultPanel panelReveal" aria-live="polite">
          {!searched ? <div className="emptyState resultContent"><div className="emptyRoute">···</div><h2>검색 결과가 여기에 표시됩니다</h2><p>약품명을 입력하면 참여 약국의 직접 응답을 거리순으로 확인할 수 있어요.</p></div> : <div className="resultContent" key={query}><div className="resultHeader"><div><small>“{query}” 문의 결과</small><h2>3곳이 응답했어요</h2></div><span className="liveBadge"><i /> 실시간</span></div><div className="resultList">{pharmacies.map((pharmacy, index) => <article className="pharmacyCard staggerItem" key={pharmacy.name}><span className="rank">{index + 1}</span><div className="pharmacyInfo"><h3>{pharmacy.name}</h3><p>{pharmacy.distance} · {pharmacy.time} · 10분간 유효</p></div><span className={`responseBadge ${pharmacy.tone}`}>{pharmacy.status}</span><button type="button" className="smallButton">상세 보기</button></article>)}</div><p className="legalLine">모든 결과는 거리순이며, 최종 조제 가능 여부는 현장 약사가 판단합니다.</p></div>}
        </section>
      </div>
    </main>
  );
}
