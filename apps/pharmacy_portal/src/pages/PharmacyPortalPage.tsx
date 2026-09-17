import { useState } from 'react';

type Reply = '원처방약 있음' | '후보 상담 가능' | '없음' | '확인 필요';
type Inquiry = { id: string; medicines: string[]; distance: string; remaining: string; received: string };

const initialInquiries: Inquiry[] = [
  { id: 'YKR-2401', medicines: ['세파클러캡슐 250mg', '록소프로펜정'], distance: '약 420m', remaining: '08:42', received: '2분 전' },
  { id: 'YKR-2402', medicines: ['아세트아미노펜정 500mg'], distance: '약 760m', remaining: '11:15', received: '방금' },
  { id: 'YKR-2403', medicines: ['암로디핀정 5mg'], distance: '약 1.1km', remaining: '06:31', received: '4분 전' },
];

export function PharmacyPortalPage() {
  const [selected, setSelected] = useState<Inquiry>(initialInquiries[0]);
  const [replies, setReplies] = useState<Record<string, Reply>>({});
  const reply = (value: Reply) => setReplies((current) => ({ ...current, [selected.id]: value }));

  return (
    <main className="portalPage contentWidth">
      <section className="portalTop revealSection"><div><span className="sectionLabel">YAKRI PARTNER</span><h1>약국포털</h1><p>새 문의를 확인하고 약국에서 직접 현재 상태를 응답해 주세요.</p></div><div className="storeStatus"><i /><span><strong>한길약국</strong><small>운영 중 · 문의 수신</small></span></div></section>
      <section className="portalStats revealSection"><article><span>새 문의</span><strong>3</strong><small>응답 대기</small></article><article><span>오늘 응답</span><strong>12</strong><small>평균 1분 48초</small></article><article><span>유효 응답</span><strong>5</strong><small>현재 사용자에게 표시 중</small></article></section>
      <div className="portalLayout">
        <section className="inquiryListPanel panelReveal"><div className="listHeading"><h2>새 문의</h2><span>3</span></div><p className="panelCaption">남은 시간이 짧은 문의부터 표시됩니다.</p><div className="inquiryList">{initialInquiries.map((inquiry) => <button type="button" className={`inquiryItem ${selected.id === inquiry.id ? 'selected' : ''}`} key={inquiry.id} onClick={() => setSelected(inquiry)}><span className="timer">{inquiry.remaining}</span><div><strong>{inquiry.medicines[0]}</strong><small>{inquiry.medicines.length}개 품목 · {inquiry.distance} · {inquiry.received}</small></div>{replies[inquiry.id] && <b>응답 완료</b>}</button>)}</div></section>
        <section className="inquiryDetail detailSwap" key={selected.id}>
          <div className="detailHeader"><div><small>문의 번호 {selected.id}</small><h2>조제 상담 가능 여부를 확인해 주세요</h2></div><span className="countdown">{selected.remaining}</span></div>
          <div className="privacyBanner">환자의 이름·전화번호·정확한 위치·처방전 원본은 제공되지 않습니다.</div>
          <div className="medicineList">{selected.medicines.map((medicine, index) => <article className="staggerItem" key={medicine}><span>{index + 1}</span><div><strong>{medicine}</strong><small>사용자가 OCR 결과를 확인한 약품명</small></div><button type="button">상세 정보</button></article>)}</div>
          <div className="replySection"><h3>약국 직접 응답</h3><p>현재 확인한 상태를 선택하세요. 응답은 전송 후 10분간 유효합니다.</p><div className="replyGrid">{(['원처방약 있음', '후보 상담 가능', '없음', '확인 필요'] as Reply[]).map((value) => <button type="button" className={replies[selected.id] === value ? 'chosen' : ''} key={value} onClick={() => reply(value)}>{value}</button>)}</div>{replies[selected.id] && <div className="replySuccess"><span>✓</span><div><strong>“{replies[selected.id]}”으로 응답했습니다.</strong><small>사용자에게 약국 직접 응답과 유효시간이 표시됩니다.</small></div></div>}</div>
        </section>
      </div>
    </main>
  );
}
