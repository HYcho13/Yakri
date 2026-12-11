const test = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const { Script } = require("node:vm");
const D = require("../../apps/patient_app/assets/presentation/workflow.js");
const now = Date.parse("2026-12-10T09:00:00+09:00");
function fixture() {
  const state = D.empty();
  state.stock = [
    {
      code: "A",
      name: "시연정 5mg",
      qty: 10,
      unit: "정",
      safe: 3,
      at: now - 1000,
      version: 1,
    },
    {
      code: "B",
      name: "시연캡슐 10mg",
      qty: 20,
      unit: "캡슐",
      safe: 4,
      at: now - 1000,
      version: 1,
    },
  ];
  return state;
}
function inquiry(state, groupId = "group") {
  return D.send(
    state,
    {
      groupId,
      pharmacies: [{ id: 1, name: "합성약국", d: 100 }],
      items: [
        { code: "A", name: "시연정 5mg", ing: "" },
        { code: "B", name: "시연캡슐 10mg", ing: "" },
      ],
    },
    now,
  )[0];
}
function rows(quantity = 5) {
  return [
    {
      n: 2,
      code: "A",
      name: "시연정 5mg",
      qtyRaw: String(quantity),
      unit: "정",
      exp: "",
      asof: new Date(now).toISOString(),
    },
  ];
}
test("a multi-pharmacy request is idempotent and never invents responses from stock", () => {
  const state = fixture(),
    input = {
      groupId: "multi",
      pharmacies: [
        { id: 1, name: "약국1" },
        { id: 2, name: "약국2" },
      ],
      items: [{ code: "A", name: "시연정 5mg" }],
    };
  assert.equal(D.send(state, input, now).length, 2);
  D.send(state, input, now);
  assert.equal(state.inquiries.length, 2);
  assert.ok(
    state.inquiries.every((item) => item.status === "new" && !item.ans),
  );
});
test("intake pause blocks new requests, preserves old requests and resumes at its deadline", () => {
  const state = fixture(),
    q = inquiry(state);
  D.pause(state, "1", 30, now);
  assert.equal(D.intakeOpen(state, "1", now + D.MINUTE), false);
  assert.throws(() => inquiry(state, "second"), /멈춘/);
  D.respond(state, q.id, ["available", "checking"], 15, [0], "reply", now + 1);
  assert.equal(D.intakeOpen(state, "1", now + 30 * D.MINUTE), true);
});
test("every item needs an explicit manual choice and valid response lifetime", () => {
  const state = fixture(),
    q = inquiry(state);
  assert.throws(
    () => D.respond(state, q.id, ["available"], 30, [], "a", now),
    /모든/,
  );
  assert.throws(
    () => D.respond(state, q.id, ["available", "checking"], 10, [], "b", now),
    /유효시간/,
  );
  D.respond(state, q.id, ["available", "checking"], 60, [0, 3], "c", now);
  D.respond(state, q.id, ["available", "checking"], 60, [0, 3], "c", now + 1);
  assert.equal(
    state.events.filter((e) => e.type === "response.sent").length,
    1,
  );
  assert.equal(state.inquiries[0].responseExpires, now + 60 * D.MINUTE);
});
test("extend requires a fresh response; withdraw removes it and supports a new manual answer", () => {
  const state = fixture(),
    q = inquiry(state);
  D.respond(state, q.id, ["available", "unavailable"], 15, [], "one", now);
  D.extend(state, q.id, now + 1000);
  assert.equal(state.inquiries[0].valid, 30);
  assert.throws(() => D.extend(state, q.id, now + D.HOUR), /유효한/);
  D.withdraw(state, q.id, now + 1000);
  assert.equal(state.inquiries[0].status, "new");
  D.respond(state, q.id, ["checking", "checking"], 30, [], "two", now + 2000);
  assert.equal(state.inquiries[0].status, "sent");
});
test("PII columns cannot be remapped or appear in normalized stock records", () => {
  const headers = ["약품코드", "약품명", "현재고", "단위", "환자명", "연락처"];
  const data = [["A", "시연정 5mg", "5", "정", "민감 이름", "010-1234-5678"]];
  const mapping = D.detect(headers, data),
    result = D.mappedRows(headers, data, mapping, now);
  assert.equal(mapping[4].locked, true);
  assert.ok(!JSON.stringify(result).includes("민감"));
  assert.ok(!JSON.stringify(result).includes("010-"));
  mapping[4].f = "spec";
  assert.throws(() => D.mappedRows(headers, data, mapping, now), /개인정보/);
});
test("inferred columns need confirmation; missing or duplicated uses fail closed", () => {
  const head = ["unknown", "약품명", "현재고", "단위"],
    data = [["123456789", "시연정 5mg", "5", "정"]];
  const mapping = D.detect(head, data);
  assert.throws(() => D.mappedRows(head, data, mapping, now), /추정/);
  mapping[0].confirmed = true;
  assert.equal(D.mappedRows(head, data, mapping, now).length, 1);
  mapping[1].f = "code";
  assert.throws(() => D.mappedRows(head, data, mapping, now), /같은 용도/);
});
test("full name, units, duplicate codes and source time stay distinct", () => {
  const state = fixture();
  assert.equal(
    D.inspectRows(state, [{ ...rows()[0], name: "시연정 10mg" }], now)[0].kind,
    "check",
  );
  assert.equal(
    D.inspectRows(state, [{ ...rows()[0], unit: "상자" }], now)[0].unitMismatch,
    true,
  );
  assert.ok(
    D.inspectRows(state, [...rows(), ...rows(7)], now).every(
      (row) => row.duplicate,
    ),
  );
  assert.equal(
    D.inspectRows(
      state,
      [{ ...rows()[0], asof: new Date(now - D.HOUR).toISOString() }],
      now,
    )[0].kind,
    "error",
  );
  assert.equal(
    D.inspectRows(
      state,
      [{ ...rows()[0], asof: new Date(now + D.HOUR).toISOString() }],
      now,
    )[0].kind,
    "error",
  );
  assert.throws(() => D.safe("<img src=x onerror=alert(1)>"), /문자/);
});
test("preview expiry and optimistic concurrency reject entire commits", () => {
  const state = fixture(),
    batch = D.preview(state, rows(), now);
  assert.throws(() => D.commit(state, batch, false, now), /확인란/);
  assert.throws(
    () => D.commit(state, batch, true, now + 21 * D.MINUTE),
    /만료/,
  );
  state.stock[0].version++;
  assert.throws(() => D.commit(state, batch, true, now), /다른 작업/);
  assert.equal(state.stock[0].qty, 10);
  assert.equal(state.imports.length, 0);
});
test("commit is idempotent, keeps omitted stock, and undo never clobbers a later adjustment", () => {
  const state = fixture(),
    batch = D.preview(state, rows(), now);
  const result = D.commit(state, batch, true, now);
  D.commit(state, batch, true, now + 1);
  assert.equal(state.stock[0].qty, 5);
  assert.equal(state.stock[1].qty, 20);
  assert.equal(state.imports.length, 1);
  D.adjust(state, "A", 7, "실사", 3, now + 1000);
  assert.deepEqual(D.revert(state, result.id, now + 2000), ["시연정 5mg"]);
  assert.equal(state.stock[0].qty, 7);
});
test("undo restores untouched rows only within 24 hours", () => {
  const state = fixture(),
    batch = D.preview(state, rows(), now);
  D.commit(state, batch, true, now);
  D.revert(state, batch.id, now + D.HOUR);
  assert.equal(state.stock[0].qty, 10);
  const again = D.preview(state, rows(8), now + D.HOUR);
  D.commit(state, again, true, now + D.HOUR);
  assert.throws(() => D.revert(state, again.id, now + 26 * D.HOUR), /되돌릴/);
});
test("generated reference scripts parse and contain no remote spreadsheet or font dependency", () => {
  for (const kind of ["patient", "terminal"]) {
    const html = readFileSync(
      require("node:path").join(
        __dirname,
        "../../apps/patient_app/assets/presentation/generated",
        kind + ".html",
      ),
      "utf8",
    );
    const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)];
    assert.ok(scripts.length >= 2);
    for (const match of scripts) new Script(match[1]);
    assert.ok(!html.includes("cdnjs.cloudflare.com"));
    assert.ok(!html.includes("fonts.googleapis.com"));
  }
});

test("auto pause follows Korean pharmacy hours and still permits turning the option off", () => {
  const state = fixture();
  state.pharmacies = [{ id: 1, hours: "09:00 ~ 21:00" }];
  state.settings["1"] = { autoPause: true };
  assert.equal(
    D.intakeOpen(state, 1, Date.parse("2026-12-11T22:00:00+09:00")),
    false,
  );
  assert.equal(
    D.intakeOpen(state, 1, Date.parse("2026-12-11T09:00:00+09:00")),
    true,
  );
  state.settings["1"].autoPause = false;
  assert.equal(
    D.intakeOpen(state, 1, Date.parse("2026-12-11T22:00:00+09:00")),
    true,
  );
});

test("inventory edits stay in the selected pharmacy and preserve the synthetic catalog", () => {
  const state = fixture();
  D.atPharmacy(state, "one", (scoped) =>
    D.adjust(scoped, "A", 3, "실사", 1, now),
  );
  assert.equal(D.stockFor(state, "one")[0].qty, 3);
  assert.equal(D.stockFor(state, "two")[0].qty, 10);
  assert.equal(state.stock[0].qty, 10);
});
