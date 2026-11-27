// Injected only into the authorized terminal document.
{
  const device = document.querySelector('#dev');
  const send = value => window.webkit.messageHandlers.yakriCounter.postMessage(value);
  const tabs = [
    ['inbox', '문의 응답', I.inbox], ['stock', '재고', I.box],
    ['file', '파일 올리기', I.upload], ['settings', '설정', I.gear],
  ];
  const filters = [['pending', '응답 필요'], ['done', '응답 완료'], ['closed', '종료']];
  const choices = [
    ['available', '보유 확인', 'c-ok'], ['unavailable', '미보유', 'c-no'],
    ['consultation_possible', '상담 가능', 'c-cons'], ['checking', '확인 필요', 'c-chk'],
  ];
  const labels = {
    waitingReceipt: '접수 대기', waitingResponse: '응답 대기', responseReady: '응답 완료',
    responseStale: '응답 유효기간 종료', responseUnverified: '응답 완료', expired: '만료',
    cancelled: '취소', unavailable: '종료',
  };
  const escape = value => String(value ?? '').replace(/[&<>"']/g, c => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  })[c]);
  const date = value => value ? value.slice(0, 16).replace('T', ' ') : '';
  const group = ({phase}) => phase.startsWith('waiting') ? 'pending'
    : phase.startsWith('response') ? 'done' : 'closed';
  const pageSize = 50;
  const state = {
    tab: 'inbox', filter: 'pending', scopes: null, inquiryPharmacy: '', stockPharmacy: '',
    inquiries: [], stock: [], total: 0, offset: 0, search: '', preview: null,
    selected: null, draft: [], detail: false, busy: '', error: '', notice: '',
    reference: null, confirmCsv: false, applied: false, canRetryResponse: true,
    pollFailed: false, accessChanged: false, checkingCsv: false,
  };
  let poll = null;
  let sequence = 0;
  const pending = new Map();
  window.yakriLiveResult = (id, payload) => {
    const callback = pending.get(id);
    if (!callback) return;
    pending.delete(id);
    callback(payload);
  };
  async function request(action, fields = {}) {
    const id = ++sequence;
    const result = await new Promise(resolve => {
      const timer = setTimeout(() => {
        pending.delete(id);
        resolve({error: '처리 결과를 확인하지 못했어요. 목록을 새로고침해 주세요.'});
      }, 180000);
      pending.set(id, payload => {
        clearTimeout(timer);
        resolve(payload);
      });
      send({requestId: id, action, ...fields});
    });
    if (result.accessChanged) {
      Object.assign(state, {scopes: null, inquiries: [], stock: [], preview: null, reference: null,
        detail: false, draft: [], selected: null, accessChanged: true, error: result.error});
      render();
    }
    if (result.error) throw new Error(result.error);
    return result;
  }
  const busy = text => `<p class="card sub" role="status">${text}</p>`;
  const wide = () => document.documentElement.clientWidth >= 900;
  const selected = () => state.inquiries.find(row => row.id === state.selected);
  function scope(kind, id) {
    const scopes = state.scopes?.[kind] ?? [];
    if (!scopes.length) return busy('이 작업을 할 수 있는 소속 약국이 없어요.');
    return `<label class="live-scope"><span>약국</span><select data-scope="${kind}">
      ${scopes.map(p => `<option value="${escape(p.id)}" ${p.id === id ? 'selected' : ''}>${escape(p.name)}</option>`).join('')}
      </select></label>`;
  }
  function referenceLine(index) {
    if (!state.reference) return '<p class="sub">참고 재고를 확인하지 못했어요.</p>';
    if (!state.reference.allowed) return '<p class="sub">이 약국의 재고 조회 권한이 없어요.</p>';
    const row = state.reference.rows[index];
    if (!row) return '<p class="sub">공식 코드가 일치하는 재고 기록이 없어요.</p>';
    return `<div class="stock"><span>참고 재고</span><b>${escape(row.quantity)} ${escape(row.unit)}</b>
      <span class="src">${escape(date(row.asOf))} 기준${row.stale ? ' · 재확인 필요' : ''}</span></div>`;
  }
  function inquiryBody() {
    const details = selected();
    const rows = state.inquiries.filter(row => group(row) === state.filter);
    const list = `<section class="ilist">
      <div class="live-tools">${scope('inquiries', state.inquiryPharmacy)}
      <button class="btn" data-action="refresh">새로고침</button></div>
      <div class="filters">${filters.map(([key, name]) => `<button class="chip" data-filter="${key}" aria-pressed="${state.filter === key}">${name}<span class="n">${state.inquiries.filter(row => group(row) === key).length}</span></button>`).join('')}</div>
      <div class="scroll">${rows.length ? rows.map(row => `<button class="iitem" data-inquiry="${escape(row.id)}" aria-current="${row.id === state.selected}">
        <span class="r1">${escape(date(row.created))}<span>${labels[row.phase] ?? '종료'}</span></span>
        <b>${escape(row.medicines[0] ?? '품목 정보 없음')}${row.medicines.length > 1 ? ` 외 ${row.medicines.length - 1}개` : ''}</b>
      </button>`).join('') : busy('이 상태의 문의가 없어요.')}</div></section>`;
    const detail = details ? `<section class="idetail">
      <div class="inner scroll">
        <div class="dhead"><h2>${labels[details.phase]}</h2>${!wide() ? '<button class="btn" data-action="back">목록</button>' : ''}</div>
        ${details.responseExpires
          ? `<span class="sub">응답 유효 기한 · ${escape(new Date(details.responseExpires).toLocaleString('ko-KR'))}</span>`
          : group(details) === 'pending' && details.expires
            ? `<span class="sub">문의 마감 · ${escape(new Date(details.expires).toLocaleString('ko-KR'))}</span>` : ''}
        ${details.medicines.map((medicine, index) => `<div class="item">
          <div class="h"><b>${escape(medicine)}</b></div>
          ${referenceLine(index)}
          ${details.phase === 'waitingResponse' ? `<div class="choices">${choices.map(([value, name, color]) => `<button class="choice ${color}" data-index="${index}" data-choice="${value}" aria-pressed="${state.draft[index] === value}">${name}</button>`).join('')}</div>`
            : details.responses[index] ? `<span class="sub">${escape(details.responses[index])}</span>` : ''}
        </div>`).join('')}
      </div>
      ${details.phase === 'waitingReceipt' ? '<div class="sendbar"><button class="btn pri lg" data-action="receive">문의 접수</button></div>'
        : details.phase === 'waitingResponse' ? `<div class="sendbar"><span class="msg">${state.draft.filter(Boolean).length} / ${details.medicines.length}품목 선택</span><button class="btn pri lg" data-action="respond" ${state.draft.filter(Boolean).length === details.medicines.length && details.medicines.length && state.canRetryResponse ? '' : 'disabled'}>응답 보내기</button></div>` : ''}
    </section>` : '<section class="empty"><b>문의 선택</b><span>목록에서 문의를 열어 주세요.</span></section>';
    return wide() ? list + detail : state.detail && details ? detail : list;
  }
  function stockRows(rows, emptyText, showStale = true) {
    if (!rows.length) return busy(emptyText);
    return `<div class="tablewrap"><table class="live-table"><thead><tr><th>약품명 · 코드</th><th>수량</th><th>출처 · 재고 기준</th></tr></thead>
      <tbody>${rows.map(row => `<tr><td><b>${escape(row.name)}</b><br><span class="sub">${escape(row.code)}</span></td>
        <td>${escape(row.quantity)} ${escape(row.unit)}</td><td>${({csv:'CSV', mysql_demo:'MySQL 모의 자료'})[row.source] ?? '기록'}<br>${escape(date(row.asOf))}${showStale && row.stale ? '<br><span class="tag t-orange">재확인 필요</span>' : ''}</td></tr>`).join('')}</tbody></table></div>`;
  }
  function stockBody() {
    return `<section class="inv">
      <div class="live-tools">${scope('inventory', state.stockPharmacy)}<button class="btn" data-action="refresh">새로고침</button></div>
      <p class="sub live-note">기준시각의 재고 기록이에요. 방문 전 약국에서 실제 재고와 조제 가능 여부를 확인해 주세요.</p>
      <form class="live-tools" id="live-search"><label class="live-scope"><span>약품명·코드</span><input name="search" maxlength="100" value="${escape(state.search)}"></label>
        <button class="btn pri" ${state.stockPharmacy ? '' : 'disabled'}>검색</button>
      </form>
      ${stockRows(state.stock, '조회된 재고가 없어요.')}
      <div class="live-tools"><button class="btn" data-action="previous" ${state.offset > 0 ? '' : 'disabled'}>이전</button>
        <span class="sub">전체 ${state.total}품목</span><button class="btn" data-action="next" ${state.offset + pageSize < state.total ? '' : 'disabled'}>다음</button></div>
    </section>`;
  }
  function uploadBody() {
    const preview = state.preview;
    const stage = state.applied ? 4 : preview ? 3 : state.checkingCsv ? 2 : 1;
    return `<section class="inv">
      <div class="live-tools">${scope('inventory', state.stockPharmacy)}</div>
      <ol class="live-tools" aria-label="재고 반영 단계">${['파일 선택', 'CSV 형식 검사', '대조·검토', '반영 완료']
        .map((name, index) => `<li class="tag ${stage === index + 1 ? 't-blue' : 't-gray'}" ${stage === index + 1 ? 'aria-current="step"' : ''}>${name}</li>`).join('')}</ol>
      <div class="card"><b>재고 CSV</b><p class="sub">약품코드, 약품명, 재고수량, 단위, 재고기준시각이 포함된 UTF-8 CSV를 선택해 주세요. 최대 1MB·500행입니다.</p>
      <button class="btn pri lg" data-action="preview" ${state.stockPharmacy ? '' : 'disabled'}>CSV 파일 선택</button></div>
      ${preview ? `<div class="card"><b>반영 전 확인 · ${preview.rows.length}품목</b>
        <ul>${preview.errors.map(error => `<li>${escape(error)}</li>`).join('')}</ul>
        <p class="sub">제품·수량·단위·기준시각을 대조해 주세요. 파일에 없는 품목은 기존 기록으로 유지돼요.</p>
        <label><input type="checkbox" id="confirm-csv" ${state.confirmCsv ? 'checked' : ''} ${preview.canCommit ? '' : 'disabled'}>
          재고 기준시각과 수량을 확인했어요. 문의 응답의 참고 자료로 사용합니다.</label>
        <button class="btn pri" data-action="commit" ${preview.canCommit && state.confirmCsv ? '' : 'disabled'}>확인한 재고 반영</button>
        <button class="btn" data-action="discard">미리보기 닫기</button></div>
        ${stockRows(preview.rows, '반영 가능한 품목이 없어요.', false)}` : ''}
      </section>`;
  }
  function settingsBody() {
    return `<section class="inv scroll"><div class="card"><h3>약국 업무 세션</h3>
      <div class="srow"><span class="t"><b>로그아웃</b><span>다음 근무자는 담당자 계정으로 다시 로그인해 주세요.</span></span>
        <button class="btn danger" data-action="exit">로그아웃</button></div>
    </div><div class="card"><h3>기기 연결</h3><p class="sub">외부 POS · 연결 설정 필요</p>
      <button class="btn" data-action="payment">결제 시연 열기</button></div></section>`;
  }
  let lastScene = '';
  function render() {
    const isWide = wide();
    const listPositions = [...device.querySelectorAll('.scroll,.tablewrap')].map(node => node.scrollTop);
    const scene = [state.tab, state.detail && state.selected, Boolean(state.preview)].join(':');
    device.className = `device live-device${isWide ? '' : ' portrait'}${innerWidth < 600 ? ' narrow' : ''}`;
    device.style.width = document.documentElement.clientWidth + 'px';
    device.style.height = document.documentElement.clientHeight + 'px';
    const pharmacy = state.tab === 'stock' || state.tab === 'file'
      ? state.scopes?.inventory.find(p => p.id === state.stockPharmacy)
      : state.scopes?.inquiries.find(p => p.id === state.inquiryPharmacy);
    const pendingCount = state.inquiries.filter(row => group(row) === 'pending').length;
    const nav = tabs.map(([key, name, icon]) => `<button class="nav" data-tab="${key}" ${state.tab === key ? 'aria-current="page"' : ''}>${icon}${name}${key === 'inbox' && pendingCount ? `<span class="badge">${pendingCount}</span>` : ''}</button>`).join('');
    const body = state.scopes ? {
      inbox: inquiryBody, stock: stockBody, file: uploadBody, settings: settingsBody,
    }[state.tab]() : '<div class="empty"><button class="btn" data-action="refresh">다시 불러오기</button></div>';
    const visibleBody = state.accessChanged ? '<div class="empty"><b>담당자 권한을 다시 확인해 주세요.</b></div>' : body;
    device.innerHTML = `${isWide ? `<aside class="rail"><div class="brand">${MARK}<div><b>약리</b><span>약국 단말기</span></div></div>${nav}</aside>` : ''}
      <main class="main"><header class="top"><h1>${brandMark(24)}${tabs.find(tab => tab[0] === state.tab)[1]}</h1><span class="gap"></span><span class="pos">${escape(pharmacy?.name ?? '담당자 업무')}</span>
      ${!state.scopes ? '<button class="btn" data-action="exit">로그아웃</button>' : ''}</header>
      <div class="live-message" aria-live="polite">${escape(state.error || state.busy || state.notice || (state.pollFailed ? '문의 자동 갱신이 지연되고 있어요.' : ''))}</div>
      <div class="body" aria-busy="${Boolean(state.busy)}">${visibleBody}</div>
      ${isWide ? '' : `<nav class="tabbar">${nav}</nav>`}</main>`;
    if (lastScene && scene !== lastScene) device.querySelector('.body').classList.add('yakri-enter');
    if (scene === lastScene) {
      [...device.querySelectorAll('.scroll,.tablewrap')].forEach((node, index) => {
        node.scrollTop = listPositions[index] ?? 0;
      });
    }
    lastScene = scene;
    if (state.busy) {
      device.querySelectorAll('button, input, select').forEach(control => { control.disabled = true; });
    }
  }
  async function loadScopes() {
    state.scopes = await request('scopes');
    state.inquiryPharmacy = state.scopes.inquiries[0]?.id ?? '';
    state.stockPharmacy = state.scopes.inventory.find(row => row.id === state.inquiryPharmacy)?.id
      ?? state.scopes.inventory[0]?.id ?? '';
  }
  async function refresh() {
    if (!state.scopes) await loadScopes();
    if (state.tab === 'inbox' && state.inquiryPharmacy) {
      await refreshInquiries(state.inquiryPharmacy);
    }
    if (state.tab === 'stock' && state.stockPharmacy) {
      const {rows, total} = await request('inventory', {
        pharmacy: state.stockPharmacy, search: state.search, offset: state.offset,
      });
      state.stock = rows;
      state.total = total;
    }
  }
  async function refreshInquiries(pharmacy) {
    const {rows} = await request('inquiries', {pharmacy});
    if (state.tab !== 'inbox' || state.inquiryPharmacy !== pharmacy) return false;
    const changed = JSON.stringify(state.inquiries) !== JSON.stringify(rows);
    state.inquiries = rows;
    state.canRetryResponse = true;
    if (!selected()) Object.assign(state, {selected: null, detail: false, draft: [], reference: null});
    return changed;
  }
  function pollInquiries() {
    if (poll || state.busy || state.accessChanged || document.hidden ||
        state.tab !== 'inbox' || !state.inquiryPharmacy) return;
    const pharmacy = state.inquiryPharmacy;
    poll = refreshInquiries(pharmacy).then(changed => {
      const recovered = state.pollFailed;
      state.pollFailed = false;
      if (!state.busy && (changed || recovered)) render();
    }).catch(() => {
      if (!state.accessChanged && state.tab === 'inbox' && state.inquiryPharmacy === pharmacy) {
        if (!state.pollFailed && !state.busy) {
          state.pollFailed = true;
          render();
        }
      }
    }).finally(() => { poll = null; });
  }
  async function perform(message, work) {
    if (state.busy) return;
    Object.assign(state, {busy: message, error: '', notice: ''});
    render();
    try {
      await poll;
      await work();
    } catch (error) {
      state.error = error.message;
    } finally {
      state.busy = '';
      render();
    }
  }
  async function handle(action) {
    const inquiry = selected();
    switch (action) {
      case 'refresh': return perform('업무 정보를 불러오는 중', refresh);
      case 'previous':
      case 'next':
        state.offset += action === 'next' ? pageSize : -pageSize;
        return perform('재고를 불러오는 중', refresh);
      case 'reference':
        if (!inquiry) return;
        return perform('참고 재고를 불러오는 중', async () => {
          state.reference = await request('referenceStock', {pharmacy: state.inquiryPharmacy, id: inquiry.id});
        });
      case 'receive':
      case 'respond':
        if (!inquiry || (action === 'respond' && !state.canRetryResponse)) return;
        return perform(action === 'receive' ? '접수 중' : '응답을 보내는 중', async () => {
          if (action === 'respond') state.canRetryResponse = false;
          await request(action, {pharmacy: state.inquiryPharmacy, id: inquiry.id, statuses: state.draft});
          state.draft = [];
          await refresh();
          if (action === 'respond') state.filter = 'done';
          state.notice = action === 'receive' ? '문의를 접수했어요.' : '응답을 보냈어요.';
        });
      case 'preview':
        Object.assign(state, {preview: null, confirmCsv: false, applied: false, checkingCsv: true});
        return perform('CSV를 선택하고 형식을 확인하는 중', async () => {
          try {
            const result = await request('preview', {pharmacy: state.stockPharmacy});
            if (!result.cancelled) state.preview = result;
          } finally {
            state.checkingCsv = false;
          }
        });
      case 'commit':
        if (!state.preview?.canCommit || !state.confirmCsv) return;
        return perform('확인한 재고를 반영하는 중', async () => {
          state.preview = null;
          const result = await request('commit', {pharmacy: state.stockPharmacy, confirmed: true});
          state.applied = true;
          state.notice = result.message;
        });
      case 'discard':
        return perform('미리보기를 닫는 중', async () => {
          Object.assign(state, {preview: null, confirmCsv: false});
          await request('discard', {pharmacy: state.stockPharmacy});
        });
      case 'back': state.detail = false; break;
      case 'exit': return perform('로그아웃 중', () => request('exit'));
      case 'payment': send('openPayment'); return;
    }
    render();
  }
  device.addEventListener('click', event => {
    const button = event.target.closest('button');
    if (!button || button.disabled || state.busy) return;
    const {tab, action, inquiry, filter, index, choice} = button.dataset;
    if (action) return handle(action);
    if (tab) {
      if (tab === state.tab) return;
      state.tab = tab;
      if (tab === 'stock' || tab === 'inbox') return perform('업무 정보를 불러오는 중', refresh);
      state.error = '';
      state.notice = '';
    }
    if (filter) {
      state.filter = filter;
      state.selected = null;
      state.draft = [];
      state.detail = false;
    }
    if (inquiry) {
      if (state.selected !== inquiry) state.draft = [];
      state.selected = inquiry;
      state.detail = true;
      state.reference = null;
      return handle('reference');
    }
    if (choice) state.draft[Number(index)] = choice;
    render();
  });
  device.addEventListener('change', event => {
    if (event.target.id === 'confirm-csv') {
      state.confirmCsv = event.target.checked;
      device.querySelector('[data-action="commit"]').disabled = !state.confirmCsv;
      return;
    }
    const {scope: kind} = event.target.dataset;
    if (!kind || state.busy) return;
    if (kind === 'inquiries') {
      state.inquiryPharmacy = event.target.value;
      Object.assign(state, {inquiries: [], selected: null, draft: [], detail: false});
    } else {
      state.stockPharmacy = event.target.value;
      Object.assign(state, {stock: [], total: 0, offset: 0, preview: null, confirmCsv: false, applied: false});
    }
    perform('선택한 약국을 불러오는 중', refresh);
  });
  device.addEventListener('submit', event => {
    event.preventDefault();
    if (state.busy || event.target.id !== 'live-search') return;
    state.search = new FormData(event.target).get('search').trim();
    state.offset = 0;
    perform('재고를 검색하는 중', refresh);
  });
  addEventListener('resize', render);
  setInterval(pollInquiries, 5000);
  render();
  document.fonts.ready.then(() => requestAnimationFrame(() => requestAnimationFrame(() => {
    send('terminalReady');
    perform('약국 업무를 불러오는 중', refresh);
  })));
  return;
}
