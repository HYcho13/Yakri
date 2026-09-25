const baseStyle = `
  :root{color-scheme:light;font-family:-apple-system,BlinkMacSystemFont,"Noto Sans KR",sans-serif;color:#07152a;background:#f7f9fc}
  body{margin:0}.wrap{max-width:760px;margin:0 auto;padding:40px 22px 72px}nav{display:flex;gap:16px;flex-wrap:wrap;margin-bottom:32px}
  a{color:#087f6f;font-weight:700}h1{font-size:32px;line-height:1.25}h2{margin-top:32px;font-size:20px}p,li{line-height:1.75;color:#34445b}
  .notice{padding:16px;border-radius:14px;background:#eaf9f4;color:#125a46}.meta{color:#66758a;font-size:14px}
`;

const terms = `
<h1>YakRi 서비스 이용약관</h1><p class="meta">시행일 2026-09-17 · 버전 2026-09-17</p>
<p class="notice">YakRi는 의약품을 추천하거나 조제 가능 여부를 확정하는 서비스가 아닙니다. 최종 조제와 대체조제 판단은 처방전 원본과 환자 상태를 확인한 현장 약사에게 있습니다.</p>
<h2>1. 서비스 목적</h2><p>사용자가 확인한 의약품명과 대략적인 문의 반경을 참여 약국에 전달하고, 약국이 직접 입력한 답변을 연결합니다.</p>
<h2>2. 제공하지 않는 기능</h2><ul><li>특정 약국 자동 추천 또는 유료 우선 노출</li><li>자동 재고·조제·대체 가능 판정</li><li>의약품 가격 비교, 결제, 배송 또는 대리수령</li></ul>
<h2>3. 사용자 책임</h2><p>OCR 결과와 직접 입력한 약품명을 전송 전에 확인해야 하며, 앱의 응답만으로 복약 또는 방문을 결정해서는 안 됩니다.</p>
<h2>4. 약국 응답</h2><p>응답은 약국이 직접 입력한 시점의 정보이며 유효시간 이후에는 재확인이 필요합니다. 방문 전 전화 확인을 권장합니다.</p>
<h2>5. 계정 종료</h2><p>앱의 설정 및 계정 화면에서 비밀번호로 본인 확인 후 계정과 연결 데이터를 영구 삭제할 수 있습니다.</p>
<h2>6. 변경과 문의</h2><p>중요한 변경은 새 버전 동의 화면에서 알립니다. 운영 주체의 최종 명칭과 고객지원 연락처는 스토어 제출 전 확정해 이 페이지에 반영합니다.</p>`;

const privacy = `
<h1>YakRi 개인정보 처리방침</h1><p class="meta">시행일 2026-09-17 · 버전 2026-09-17</p>
<p class="notice">YakRi는 서비스 제공에 필요한 정보만 처리하며 처방전 원본과 정확한 위치를 서버에 저장하지 않습니다.</p>
<h2>1. 처리 항목과 목적</h2><ul><li>이메일·인증정보: 회원 식별과 로그인</li><li>사용자가 확인한 약품명, 문의 반경, 문의·응답 시각: 참여 약국 문의와 기록 제공</li><li>필수 약관 동의 버전과 시각: 동의 상태 확인</li></ul>
<h2>2. 카메라·OCR</h2><p>처방전 이미지는 기기에서만 판독합니다. 이름, 주민등록번호, 주소, 전화번호, 질병분류기호와 OCR 원문은 문의 서버로 전송하지 않으며 임시 이미지는 처리 후 삭제합니다.</p>
<h2>3. 위치</h2><p>정확한 좌표는 참여 약국 수와 거리를 계산하는 동안에만 사용하며 저장하거나 약국에 제공하지 않습니다.</p>
<h2>4. 보유와 삭제</h2><p>계정이 유지되는 동안 문의 기록과 동의 내역을 보관합니다. 사용자가 계정을 삭제하면 인증 계정과 연결된 프로필, 동의, 문의 및 후속 상태를 함께 삭제합니다. 법령상 별도 보존 의무가 생기는 경우 그 항목과 기간을 사전에 고지합니다.</p>
<h2>5. 처리 위탁과 국외 처리</h2><p>인증과 데이터베이스 운영에는 Supabase 인프라를 사용합니다. 실제 운영 지역과 계약상 처리 조건은 출시 전 개인정보 영향 검토 후 최종 고지합니다.</p>
<h2>6. 이용자의 권리</h2><p>앱에서 자신의 문의·동의 상태를 열람하고 계정과 데이터를 삭제할 수 있습니다.</p>
<h2>7. 문의</h2><p>운영 주체의 최종 명칭, 개인정보 보호 책임자와 연락처는 스토어 제출 전 확정해 이 페이지에 반영합니다.</p>`;

function page(title: string, content: string): Response {
  const html =
    `<!doctype html><html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${title}</title><style>${baseStyle}</style></head><body><main class="wrap"><nav><a href="./terms">서비스 이용약관</a><a href="./privacy">개인정보 처리방침</a></nav>${content}</main></body></html>`;
  return new Response(html, {
    headers: {
      "content-type": "text/html; charset=utf-8",
      "cache-control": "public, max-age=300",
      "x-content-type-options": "nosniff",
      "content-security-policy":
        "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; frame-ancestors 'none'",
    },
  });
}

Deno.serve((request) => {
  const name = new URL(request.url).pathname.split("/").filter(Boolean).at(-1);
  if (name === "terms") return page("YakRi 서비스 이용약관", terms);
  if (name === "privacy") return page("YakRi 개인정보 처리방침", privacy);
  return new Response("Not Found", { status: 404 });
});
