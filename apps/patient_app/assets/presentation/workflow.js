/* Shared presentation domain. No network or DOM access; repositories own I/O. */
(function (root, factory) {
  const api = factory();
  if (typeof module === "object" && module.exports) module.exports = api;
  if (root) root.YakriWorkflow = api;
})(typeof window === "object" ? window : null, function () {
  "use strict";
  const MINUTE = 60_000,
    HOUR = 60 * MINUTE;
  const choices = new Set([
    "available",
    "unavailable",
    "consultation",
    "consultation_possible",
    "checking",
  ]);
  const units = new Set([
    "정",
    "캡슐",
    "병",
    "상자",
    "박스",
    "포",
    "개",
    "매",
    "앰플",
    "바이알",
    "튜브",
    "팩",
    "mL",
    "g",
  ]);
  const pii =
    /환자|성명|주민|생년|연락처|전화|휴대|주소|처방의|보험자|고객|환자명|^이름$/;
  const clone = (value) => JSON.parse(JSON.stringify(value));
  const fail = (message) => {
    throw new Error(message);
  };
  const integer = (value) =>
    Number.isSafeInteger(Number(value)) &&
    Number(value) >= 0 &&
    Number(value) <= 1e9;
  const text = (value) => String(value ?? "").trim();
  function safe(value) {
    const result = text(value);
    if (/[<>\x00-\x08\x0b\x0c\x0e-\x1f]/.test(result) || result.length > 300)
      fail("표의 문자와 길이를 확인해 주세요.");
    return result;
  }
  function empty() {
    return {
      schema: 1,
      revision: 0,
      next: 1,
      stock: [],
      inquiries: [],
      imports: [],
      intake: {},
      settings: {},
      events: [],
      requests: {},
      patient: {},
      pharmacies: [],
    };
  }
  function event(state, type, id, now) {
    state.events.push({ type, id, at: now });
    state.events = state.events.slice(-300);
    state.revision++;
  }
  function stockFor(state, pharmacy) {
    return state.pharmacyStock?.[pharmacy] || state.stock;
  }
  function atPharmacy(state, pharmacy, operation) {
    state.pharmacyStock ||= {};
    state.pharmacyStock[pharmacy] ||= clone(state.stock);
    const catalog = state.stock;
    state.stock = state.pharmacyStock[pharmacy];
    try {
      return operation(state);
    } finally {
      state.pharmacyStock[pharmacy] = state.stock;
      state.stock = catalog;
    }
  }
  function intakeOpen(state, pharmacy, now) {
    if (state.settings[pharmacy]?.autoPause) {
      const info = state.pharmacies.find(
        (p) => String(p.id) === String(pharmacy),
      );
      const match = info?.hours?.match(/(\d{2}):(\d{2})\s*~\s*(\d{2}):(\d{2})/);
      if (match) {
        // Synthetic pharmacies are in Korea; use the pharmacy timezone, not the presenter's laptop timezone.
        const clock = new Date(now + 9 * HOUR),
          minute = clock.getUTCHours() * 60 + clock.getUTCMinutes();
        const open = Number(match[1]) * 60 + Number(match[2]),
          close = Number(match[3]) * 60 + Number(match[4]);
        const within =
          open < close
            ? minute >= open && minute < close
            : minute >= open || minute < close;
        if (!within) return false;
      }
    }
    const setting = state.intake[pharmacy];
    if (
      !setting ||
      setting.receiving ||
      (setting.until && setting.until <= now)
    )
      return true;
    return false;
  }
  function active(item, now) {
    return item.status === "new" && item.expires > now;
  }
  function query(state, id) {
    return (
      state.inquiries.find((item) => item.id === id) ||
      fail("문의를 다시 선택해 주세요.")
    );
  }
  function send(
    state,
    { pharmacies, items, groupId, via = "약 이름 검색" },
    now = Date.now(),
  ) {
    if (
      !groupId ||
      !Array.isArray(pharmacies) ||
      !pharmacies.length ||
      !Array.isArray(items) ||
      !items.length ||
      items.length > 5
    )
      fail("약품과 약국을 확인해 주세요.");
    const previous = state.inquiries.filter((item) => item.groupId === groupId);
    if (previous.length) return clone(previous);
    if (new Set(pharmacies.map((p) => String(p.id))).size !== pharmacies.length)
      fail("중복 약국이 있어요.");
    if (pharmacies.some((p) => !intakeOpen(state, p.id, now)))
      fail("문의가 잠시 멈춘 약국이 있어요. 선택을 다시 확인해 주세요.");
    const clean = items.map((item) => ({
      code: safe(item.code),
      name: safe(item.name),
      ing: safe(item.ing),
    }));
    if (clean.some((item) => !item.code || !item.name))
      fail("약품 코드와 이름을 확인해 주세요.");
    const records = pharmacies.map((pharmacy) => ({
      id: `p${state.next++}`,
      groupId,
      pharmacyId: String(pharmacy.id),
      pharmacyName: safe(pharmacy.name),
      dist: Number(pharmacy.d) || 0,
      at: now,
      expires: now + 30 * MINUTE,
      items: clone(clean),
      via: safe(via),
      status: "new",
      seen: false,
    }));
    state.inquiries.push(...records);
    event(state, "inquiry.created", groupId, now);
    return clone(records);
  }
  function respond(
    state,
    id,
    statuses,
    valid,
    memos,
    requestId,
    now = Date.now(),
  ) {
    if (!requestId) fail("전송 요청 번호가 필요해요.");
    if (state.requests[requestId]) return clone(state.requests[requestId]);
    const item = query(state, id);
    if (!active(item, now))
      fail("이미 처리했거나 만료된 문의예요. 새로고침해 주세요.");
    if (
      !Array.isArray(statuses) ||
      statuses.length !== item.items.length ||
      statuses.some((s) => !choices.has(s))
    )
      fail("모든 품목을 직접 선택해 주세요.");
    if (![15, 30, 60].includes(valid)) fail("응답 유효시간을 선택해 주세요.");
    if (
      !Array.isArray(memos) ||
      memos.some((n) => !Number.isInteger(n) || n < 0 || n > 3)
    )
      fail("안내 문구를 확인해 주세요.");
    Object.assign(item, {
      status: "sent",
      ans: statuses.slice(),
      valid,
      memos: memos.slice(),
      sentAt: now,
      responseExpires: now + valid * MINUTE,
      responseOrigin: "presentation_manual",
    });
    state.requests[requestId] = { id, sentAt: now };
    event(state, "response.sent", id, now);
    return clone(state.requests[requestId]);
  }
  function extend(state, id, now = Date.now()) {
    const item = query(state, id);
    if (item.status !== "sent" || item.responseExpires <= now)
      fail("아직 유효한 응답만 연장할 수 있어요.");
    item.valid += 15;
    item.responseExpires += 15 * MINUTE;
    event(state, "response.extended", id, now);
  }
  function withdraw(state, id, now = Date.now()) {
    const item = query(state, id);
    if (item.status !== "sent") fail("보낸 응답을 선택해 주세요.");
    item.status = "new";
    item.ans = [];
    item.memos = [];
    item.responseExpires = now;
    item.expires = Math.max(item.expires, now + 15 * MINUTE);
    event(state, "response.withdrawn", id, now);
  }
  function dismiss(state, id, now = Date.now()) {
    const item = query(state, id);
    if (!active(item, now)) fail("응답할 수 있는 문의를 선택해 주세요.");
    item.status = "expired";
    event(state, "inquiry.dismissed", id, now);
  }
  function cancelGroup(state, groupId, now = Date.now()) {
    for (const item of state.inquiries.filter(
      (q) => q.groupId === groupId && q.status === "new",
    ))
      item.status = "cancelled";
    event(state, "inquiry.cancelled", groupId, now);
  }
  function pause(state, pharmacy, minutes, now = Date.now()) {
    if (![0, 30, 60].includes(minutes)) fail("일시 중지 시간을 확인해 주세요.");
    state.intake[pharmacy] = {
      receiving: false,
      until: minutes ? now + minutes * MINUTE : null,
    };
    event(state, "intake.paused", String(pharmacy), now);
  }
  function resume(state, pharmacy, now = Date.now()) {
    state.intake[pharmacy] = { receiving: true, until: null };
    event(state, "intake.resumed", String(pharmacy), now);
  }
  const rules = [
    ["code", /보험코드|표준코드|제품코드|약품코드|EDI|코드|바코드/i],
    ["name", /제품명|약품명|품명|상품명|약명|명칭/],
    ["spec", /규격|함량|용량/],
    ["qty", /현재고|재고수량|재고|잔량|수량|잔고/],
    ["unit", /단위/],
    ["exp", /유효|사용기한|만료/],
    ["asof", /기준|일시|조회일|날짜|일자/],
  ];
  function detect(headers, rows) {
    return headers.map((header, j) => {
      if (pii.test(text(header))) return { f: "pii", c: 100, locked: true };
      const found = rules.find(([, pattern]) => pattern.test(text(header)));
      if (found) return { f: found[0], c: 96, locked: false };
      const values = rows
        .slice(0, 30)
        .map((row) => text(row[j]))
        .filter(Boolean);
      if (values.length && values.every((v) => /^\d{9}$|^\d{13}$/.test(v)))
        return { f: "code", c: 82, confirmed: false };
      if (values.length && values.every((v) => /^\d+$/.test(v)))
        return { f: "qty", c: 64, confirmed: false };
      return { f: "skip", c: 0 };
    });
  }
  function mappedRows(headers, rows, mapping, now = Date.now()) {
    if (rows.length > 5000) fail("한 번에 5,000품목까지 가져올 수 있어요.");
    headers.forEach((header, i) => {
      if (pii.test(text(header)) && mapping[i].f !== "pii")
        fail("개인정보 열은 다른 용도로 바꿀 수 없어요.");
    });
    const enabled = mapping.filter((m) => !["pii", "skip"].includes(m.f));
    if (new Set(enabled.map((m) => m.f)).size !== enabled.length)
      fail("같은 용도를 여러 열에 지정할 수 없어요.");
    if (enabled.some((m) => m.c > 0 && m.c < 90 && !m.confirmed))
      fail("값으로 추정한 열의 용도를 확인해 주세요.");
    for (const field of ["code", "name", "qty", "unit"])
      if (!mapping.some((m) => m.f === field))
        fail("약품코드·약품명·재고수량·단위가 필요해요.");
    const index = (name) => mapping.findIndex((m) => m.f === name);
    const value = (row, name) =>
      index(name) < 0 ? "" : safe(row[index(name)]);
    return rows.map((row, i) => ({
      n: i + 2,
      code: value(row, "code"),
      name: [value(row, "name"), value(row, "spec")].filter(Boolean).join(" "),
      qtyRaw: value(row, "qty"),
      unit: value(row, "unit"),
      exp: value(row, "exp"),
      asof: value(row, "asof") || new Date(now).toISOString(),
    }));
  }
  function inspectRows(state, rows, now = Date.now()) {
    const counts = new Map();
    rows.forEach((row) =>
      counts.set(row.code, (counts.get(row.code) || 0) + 1),
    );
    return rows.map((raw) => {
      const row = { ...raw, qty: Number(raw.qtyRaw) },
        hit = state.stock.find((s) => s.code === row.code);
      const error = (why) => ({ ...row, kind: "error", why });
      if (!/^\d+$/.test(raw.qtyRaw) || !integer(raw.qtyRaw))
        return error("수량은 0 이상의 정수여야 해요.");
      if (!units.has(row.unit)) return error("단위를 확인해 주세요.");
      if (!row.code || !row.name)
        return error("약품코드와 전체 이름을 확인해 주세요.");
      const stamp = Date.parse(row.asof);
      if (
        !Number.isFinite(stamp) ||
        !/(Z|[+-]\d{2}:\d{2})$/.test(row.asof) ||
        stamp > now + 5 * MINUTE
      )
        return error("시간대가 있는 기준시각을 확인해 주세요.");
      if (hit && stamp < hit.at)
        return error("기존보다 오래된 기록은 반영하지 않아요.");
      if (counts.get(row.code) > 1)
        return {
          ...row,
          kind: "check",
          why: "같은 코드가 여러 줄이에요. 사용할 한 행만 남겨 주세요.",
          duplicate: true,
        };
      if (!hit)
        return { ...row, kind: "new", why: "기준정보에서 찾지 못했어요." };
      if (hit.unit !== row.unit)
        return {
          ...row,
          kind: "check",
          why: "단위가 달라요. 자동 환산하지 않아요.",
          unitMismatch: true,
        };
      if (hit.name !== row.name)
        return {
          ...row,
          kind: "check",
          why: `코드는 맞는데 전체 이름이 달라요 · ${hit.name}`,
          sug: clone(hit),
        };
      return {
        ...row,
        kind: hit.qty === row.qty ? "same" : "change",
        before: hit.qty,
        version: hit.version || 1,
      };
    });
  }
  function preview(state, rows, now = Date.now()) {
    const result = inspectRows(state, rows, now);
    return {
      id: `import-${state.next++}`,
      at: now,
      expires: now + 20 * MINUTE,
      rows: result,
      versions: Object.fromEntries(
        state.stock.map((r) => [r.code, r.version || 1]),
      ),
    };
  }
  function commit(state, batch, confirmed, now = Date.now()) {
    if (!confirmed) fail("반영 전 확인란을 체크해 주세요.");
    const prior = state.imports.find((p) => p.id === batch.id);
    if (prior) return clone(prior);
    if (batch.expires <= now)
      fail("미리보기가 만료됐어요. 다시 대조해 주세요.");
    const eligible = batch.rows.filter(
      (row) =>
        ["change", "same"].includes(row.kind) ||
        (row.kind === "check" &&
          row.ok &&
          row.sug &&
          !row.duplicate &&
          !row.unitMismatch),
    );
    if (!eligible.length) fail("반영 가능한 행이 없어요.");
    const seen = new Set();
    for (const row of eligible) {
      if (seen.has(row.code)) fail("같은 코드의 행은 하나만 골라 주세요.");
      seen.add(row.code);
      const current = state.stock.find((r) => r.code === row.code);
      if (!current || (current.version || 1) !== batch.versions[row.code])
        fail("다른 작업에서 재고가 바뀌었어요. 다시 대조해 주세요.");
      if (current.unit !== row.unit || !integer(row.qty))
        fail("단위와 수량을 다시 확인해 주세요.");
    }
    const history = {
      id: batch.id,
      at: now,
      until: now + 24 * HOUR,
      before: [],
      applied: {},
      count: 0,
    };
    for (const row of eligible) {
      const current = state.stock.find((r) => r.code === row.code);
      if (current.qty === row.qty && current.at === Date.parse(row.asof))
        continue;
      history.before.push(clone(current));
      Object.assign(current, {
        qty: row.qty,
        src: "file",
        at: Date.parse(row.asof),
        importedAt: now,
        exp: row.exp || current.exp,
        version: (current.version || 1) + 1,
      });
      history.applied[current.code] = current.version;
      history.count++;
    }
    state.imports.push(history);
    state.imports = state.imports.filter((p) => p.until > now);
    event(state, "inventory.committed", batch.id, now);
    return clone(history);
  }
  function revert(state, id, now = Date.now()) {
    const batch = state.imports.find((p) => p.id === id);
    if (!batch || batch.until <= now || batch.reverted)
      fail("되돌릴 수 있는 반영 기록을 선택해 주세요.");
    const skipped = [];
    for (const before of batch.before) {
      const current = state.stock.find((r) => r.code === before.code);
      if (!current || current.version !== batch.applied[before.code]) {
        skipped.push(before.name);
        continue;
      }
      Object.assign(current, before, { version: current.version + 1 });
    }
    batch.reverted = true;
    event(state, "inventory.reverted", id, now);
    return skipped;
  }
  function adjust(state, code, quantity, reason, safety, now = Date.now()) {
    if (!integer(quantity) || !integer(safety) || !safe(reason))
      fail("수량·안전재고·보정 사유를 확인해 주세요.");
    const item =
      state.stock.find((s) => s.code === code) ||
      fail("재고 품목을 다시 선택해 주세요.");
    Object.assign(item, {
      qty: Number(quantity),
      safe: Number(safety),
      reason: safe(reason),
      src: "manual",
      at: now,
      importedAt: now,
      version: (item.version || 1) + 1,
    });
    event(state, "inventory.adjusted", code, now);
  }
  return {
    stockFor,
    atPharmacy,
    MINUTE,
    HOUR,
    empty,
    clone,
    safe,
    pii,
    send,
    respond,
    extend,
    withdraw,
    dismiss,
    cancelGroup,
    pause,
    resume,
    intakeOpen,
    detect,
    mappedRows,
    inspectRows,
    preview,
    commit,
    revert,
    adjust,
  };
});
