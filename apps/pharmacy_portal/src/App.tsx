const inquiries = [
  { id: 'YKR-2401', medicines: 2, distance: '420m', remaining: '08:42' },
  { id: 'YKR-2402', medicines: 1, distance: '760m', remaining: '11:15' },
];

export function App() {
  return (
    <main className="shell">
      <header className="header">
        <div>
          <p className="eyebrow">YAKRI PHARMACY</p>
          <h1>새 문의</h1>
        </div>
        <span className="status">운영 중</span>
      </header>
      <section className="notice">
        환자의 처방전 원본과 정확한 위치는 전달되지 않습니다. 응답은 10분간 유효합니다.
      </section>
      <section className="grid" aria-label="새 약품 문의">
        {inquiries.map((inquiry) => (
          <article className="card" key={inquiry.id}>
            <div className="cardTop">
              <strong>{inquiry.id}</strong>
              <time>{inquiry.remaining}</time>
            </div>
            <p>확인할 약품 {inquiry.medicines}개 · 약 {inquiry.distance}</p>
            <div className="actions">
              <button className="primary">문의 확인</button>
              <button className="secondary">확인 필요</button>
            </div>
          </article>
        ))}
      </section>
    </main>
  );
}

