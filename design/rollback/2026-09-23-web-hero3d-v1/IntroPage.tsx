import { Hero3D } from '../components/hero3d/Hero3D';

const steps = [
  ['01', '처방전 확인', '처방전을 기기에서 읽고 사용자가 약품명을 직접 확인합니다.'],
  ['02', '주변 약국 문의', '선택한 반경의 참여 약국에 같은 문의를 동시에 전달합니다.'],
  ['03', '약국 직접 응답', '약사가 재고와 상담 가능 여부를 직접 확인해 응답합니다.'],
  ['04', '사용자가 선택', '유효한 응답 전체를 거리순으로 보고 직접 약국을 선택합니다.'],
];

const safeguards = [
  '처방전 원본은 기본적으로 서버에 저장하지 않아요.',
  '특정 약국을 자동 추천하거나 유료로 우선 노출하지 않아요.',
  '약국 응답 시각과 유효시간을 함께 보여줘요.',
  '가격 비교·결제·배송은 MVP에서 제공하지 않아요.',
];

export function IntroPage() {
  return (
    <main>
      <section className="hero contentWidth revealSection">
        <div className="heroCopy">
          <span className="sectionLabel">PHARMACY CONNECTION</span>
          <h1>약을 찾아 헤매는 대신,<br /><em>확인하고 방문하세요.</em></h1>
          <p>YakRi는 처방약 조제 상담 가능 여부를 약국에 문의하고, 사용자가 직접 방문할 곳을 선택하도록 돕는 서비스입니다. 현재 웹의 주변 약국 목록은 해커톤 시연용입니다.</p>
          <div className="heroActions"><a className="button primaryButton" href="#/web">웹으로 체험하기</a><a className="button ghostButton" href="#/pharmacy">약국포털 보기</a></div>
          <div className="trustRow"><span>온디바이스 OCR</span><span>약국 직접 응답</span><span>거리순 정보 제공</span></div>
        </div>
        <div className="heroVisual" aria-label="YakRi 서비스 흐름 미리보기">
          <div className="visualGlow" />
          <Hero3D fallback={<PhoneMock />} />
        </div>
      </section>

      <section className="problemBand scrollReveal"><div className="contentWidth metricGrid"><div><strong>여러 번의 전화</strong><span>약국마다 다시 설명해야 하는 불편</span></div><div><strong>반복되는 헛걸음</strong><span>방문 후에야 알게 되는 품절</span></div><div><strong>어려운 의약품 정보</strong><span>상품명과 성분명의 차이</span></div></div></section>

      <section className="section contentWidth scrollReveal">
        <div className="sectionHeading"><span className="sectionLabel">HOW IT WORKS</span><h2>확인은 간단하게, 판단은 약사에게</h2><p>YakRi는 의료 판단을 대신하지 않고 환자와 약국 사이의 확인 과정을 단축합니다.</p></div>
        <div className="stepGrid">{steps.map(([number, title, description]) => <article className="stepCard" key={number}><span>{number}</span><h3>{title}</h3><p>{description}</p></article>)}</div>
      </section>

      <section className="section contentWidth splitSection scrollReveal">
        <div><span className="sectionLabel">SAFE BY DESIGN</span><h2>처방전과 위치정보를 필요한 만큼만</h2><p className="sectionDescription">처방전은 기기에서 인식하고 사용자가 확인한 약품 정보만 문의에 사용합니다. 약국에는 사용자의 정확한 위치나 처방전 원본이 전달되지 않습니다.</p></div>
        <ul className="checkList">{safeguards.map((item) => <li key={item}>{item}</li>)}</ul>
      </section>

      <section className="cta contentWidth scrollReveal"><div><span className="sectionLabel lightLabel">YAKRI PROTOTYPE</span><h2>환자 화면과 약국 화면을 모두 체험해 보세요.</h2></div><div className="heroActions"><a className="button lightButton" href="#/web">환자용 웹</a><a className="button outlineLightButton" href="#/pharmacy">약국포털</a></div></section>
    </main>
  );
}

/** 3D를 쓸 수 없는 환경(모션 감소·WebGL 미지원)에서 그대로 보이는 정적 미리보기. */
function PhoneMock() {
  return (
    <div className="phoneMock">
      <div className="phoneTop"><span>9:41</span><span>● ●</span></div>
      <p className="mockEyebrow">화면 예시 · 가상 응답</p><h2>3곳이 응답했어요</h2>
      <div className="miniMap"><span className="mapRoute" /><span className="mapPin pinA">1</span><span className="mapPin pinB">2</span><span className="mapPin pinC">3</span></div>
      <article className="resultMiniCard"><div><strong>한길약국</strong><small>420m · 응답 2분 전</small></div><span className="safeBadge">상담 가능</span></article>
    </div>
  );
}
