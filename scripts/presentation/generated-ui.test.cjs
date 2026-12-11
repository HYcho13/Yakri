const test = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const path = require("node:path");
const {
  JSDOM,
  VirtualConsole,
} = require("../../apps/pharmacy_portal/node_modules/jsdom");
const root = path.join(__dirname, "../..");
const settle = () => new Promise((resolve) => setTimeout(resolve, 15));
async function open(kind, search = "") {
  const errors = [],
    log = new VirtualConsole();
  log.on("jsdomError", (e) => {
    if (!e.message.includes("Not implemented")) errors.push(e);
  });
  const dom = new JSDOM(
    readFileSync(
      path.join(
        root,
        `apps/patient_app/assets/presentation/generated/${kind}.html`,
      ),
      "utf8",
    ),
    {
      url: "https://presentation.yakri.invalid/" + kind + "/" + search,
      runScripts: "dangerously",
      pretendToBeVisual: true,
      virtualConsole: log,
      beforeParse(w) {
        Object.defineProperty(w.crypto, "randomUUID", { value: undefined });
        w.TextDecoder = TextDecoder;
        w.TextEncoder = TextEncoder;
        w.matchMedia = () => ({ matches: false, addEventListener() {} });
        w.innerWidth = 1280;
        w.innerHeight = 900;
      },
    },
  );
  await settle();
  await settle();
  return { dom, w: dom.window, doc: dom.window.document, errors };
}
function click(doc, selector) {
  const button = doc.querySelector(selector);
  assert.ok(button, selector);
  button.click();
}

test("server-only terminal never seeds or falls back to synthetic pharmacy data", async () => {
  const { dom, w, doc, errors } = await open("terminal", "?mode=server");
  let expired = false;
  class LiveSession {
    async signIn() {
      this.session = { access_token: "synthetic-test-only" };
    }
    async signOut() {
      this.session = null;
    }
    async staffPharmacies() {
      return [
        { pharmacy_id: "assigned-only", display_name: "Assigned pharmacy" },
      ];
    }
    async inquiries() {
      if (expired)
        throw Object.assign(new Error("Session ended"), { status: 403 });
      return [
        {
          id: "server-inquiry",
          status: "queued",
          created_at: new Date().toISOString(),
          expires_at: new Date(Date.now() + 600000).toISOString(),
          medicine_items: [{ productCode: "qa", displayName: "Server item" }],
          response_items: [],
        },
      ];
    }
    async allInventory() {
      return { rows: [] };
    }
    async rpc() {
      return { receiving: true, pause_until: null };
    }
  }
  async function signIn() {
    const form = doc.querySelector("[data-server-login] form");
    form.elements.email.value = "qa@example.invalid";
    form.elements.password.value = "synthetic-test-only";
    form.dispatchEvent(
      new w.Event("submit", { bubbles: true, cancelable: true }),
    );
    await settle();
    assert.equal(form.elements.password.value, "");
  }
  try {
    assert.equal(doc.getElementById("dev").hidden, true);
    assert.equal(w.YakriRepository.get().stock.length, 0);
    assert.ok(doc.querySelector(".presentationServerEntry"));
    assert.equal(doc.querySelector("[data-login-close]"), null);
    assert.equal(
      doc.querySelector("[data-presentation-scope]").options.length,
      0,
    );
    w.YakriLiveRepository = LiveSession;
    await signIn();
    assert.equal(doc.getElementById("dev").hidden, false);
    assert.ok(doc.body.textContent.includes("Server item"));
    const scope = doc.querySelector("[data-presentation-scope]");
    assert.equal(scope.options.length, 1);
    assert.equal(scope.value, "assigned-only");
    assert.equal(doc.querySelector(".who b").textContent, "약국 담당자");
    assert.equal(doc.querySelector(".who .av").textContent, "약");
    assert.equal(
      doc.querySelector(".who > div > span").textContent,
      "연결된 약국 업무 중",
    );
    expired = true;
    [...doc.querySelectorAll("button")]
      .find((b) => b.textContent === "서버 연결 중")
      .click();
    await settle();
    assert.equal(doc.getElementById("dev").hidden, true);
    assert.ok(!doc.body.textContent.includes("Server item"));
    expired = false;
    await signIn();
    click(doc, '[data-go="set"]');
    assert.ok(!doc.querySelector(".main").textContent.includes("김약사"));
    assert.ok(!doc.querySelector(".main").textContent.includes("09:00~21:00"));
    assert.ok(!doc.querySelector(".main").textContent.includes("iPad mini"));
    [...doc.querySelectorAll("button")]
      .find((b) => b.textContent.trim() === "로그아웃")
      .click();
    await settle();
    assert.equal(doc.getElementById("dev").hidden, true);
    assert.ok(!doc.body.textContent.includes("Server item"));
    assert.equal(w.YakriRepository.get().stock.length, 0);
    assert.equal(
      doc.querySelector("[data-presentation-scope]").options.length,
      0,
    );
    assert.equal(errors.length, 0, errors.map((e) => e.message).join("\n"));
  } finally {
    dom.window.close();
  }
});

test("terminal applies only a valid same-origin parent theme", async () => {
  const { dom, w, doc } = await open("terminal", "?mode=server");
  try {
    const message = (origin, source, dark) =>
      w.dispatchEvent(
        new w.MessageEvent("message", {
          origin,
          source,
          data: { yakriPresentationTheme: true, dark },
        }),
      );
    message("https://other.invalid", w.parent, true);
    message(w.location.origin, null, true);
    assert.notEqual(doc.documentElement.dataset.theme, "dark");
    message(w.location.origin, w.parent, true);
    assert.equal(doc.documentElement.dataset.theme, "dark");
    message(w.location.origin, w.parent, false);
    assert.equal(doc.documentElement.dataset.theme, "light");
  } finally {
    dom.window.close();
  }
});

test("a revoked live terminal session clears server data and offers a usable password reconnect form", async () => {
  const { dom, w, doc, errors } = await open("terminal");
  let expired = false;
  class FakeLive {
    async signIn() {
      this.session = { access_token: "synthetic-test-token" };
    }
    async signOut() {
      this.session = null;
    }
    async staffPharmacies() {
      return [{ pharmacy_id: "qa-pharmacy", display_name: "QA pharmacy" }];
    }
    async inquiries() {
      if (expired)
        throw Object.assign(new Error("Session ended"), { status: 403 });
      return [
        {
          id: "qa-inquiry",
          created_at: new Date().toISOString(),
          expires_at: new Date(Date.now() + 600000).toISOString(),
          status: "queued",
          medicine_items: [{ productCode: "qa", displayName: "QA item" }],
          response_items: [],
        },
      ];
    }
    async allInventory() {
      return {
        rows: [
          {
            product_code: "qa",
            display_name: "QA item",
            quantity: 12,
            unit: "정",
            as_of: new Date().toISOString(),
            version: 1,
            source_type: "csv",
          },
        ],
      };
    }
    async rpc() {
      return { receiving: true, pause_until: null };
    }
  }
  try {
    w.YakriLiveRepository = FakeLive;
    [...doc.querySelectorAll("button")]
      .find((b) => b.textContent === "서버 연결")
      .click();
    let form = doc.querySelector("[data-server-login] form");
    form.elements.email.value = "qa@example.invalid";
    form.elements.password.value = "synthetic-only";
    form.dispatchEvent(
      new w.Event("submit", { bubbles: true, cancelable: true }),
    );
    await settle();
    assert.ok(doc.body.textContent.includes("QA item"));
    click(doc, "[data-sel]");
    assert.ok(
      doc.querySelector(".preview .sub").textContent.startsWith("QA pharmacy"),
    );
    click(doc, '[data-go="inv"]');
    assert.ok(doc.body.textContent.includes("서버 재고 · 파일 반영"));
    assert.ok(!doc.body.textContent.includes("약국 PC 커넥터 정상 연결"));
    assert.equal(doc.querySelector('[data-invf="exp"] b').textContent, "0");
    expired = true;
    [...doc.querySelectorAll("button")]
      .find((b) => b.textContent === "서버 연결 중")
      .click();
    await settle();
    assert.ok(!doc.body.textContent.includes("QA item"));
    const reconnect = [...doc.querySelectorAll("button")].find(
      (b) => b.textContent === "서버 다시 연결",
    );
    assert.ok(reconnect);
    reconnect.click();
    form = doc.querySelector("[data-server-login] form");
    const field = form.elements.password;
    field.focus();
    field.value = "synthetic-reconnect-only";
    field.dispatchEvent(new w.Event("input", { bubbles: true }));
    await settle();
    assert.equal(field.disabled, false);
    assert.equal(field.readOnly, false);
    assert.equal(doc.activeElement, field);
    assert.equal(field.value, "synthetic-reconnect-only");
    assert.equal(errors.length, 0, errors.map((e) => e.message).join("\n"));
  } finally {
    dom.window.close();
  }
});

test("live adapter logs out only its own session", async () => {
  const { dom, w } = await open("terminal");
  const urls = [];
  try {
    w.fetch = async (url) => {
      urls.push(url);
      return { ok: true, text: async () => "" };
    };
    w.AbortSignal.timeout = () => undefined;
    const repo = new w.YakriLiveRepository({
      url: "https://qa.supabase.co",
      key: "synthetic-public-key",
    });
    repo.session = { access_token: "synthetic-test-token" };
    await repo.signOut();
    assert.ok(urls[0].endsWith("/auth/v1/logout?scope=local"));
    assert.equal(repo.session, null);
  } finally {
    dom.window.close();
  }
});
test("generated terminal completes sample import and undo without leaking or remapping PII", async () => {
  const { dom, w, doc, errors } = await open("terminal");
  try {
    click(doc, '[data-go="up"]');
    click(doc, '[data-sample="xlsx"]');
    const pii = doc.querySelector('select[aria-label="최근조제환자 열 용도"]');
    assert.equal(pii.disabled, true);
    assert.ok(!doc.querySelector(".main").textContent.includes("이*영"));
    click(doc, '[data-act="analyze"]');
    assert.ok(doc.querySelector('[data-act="toapply"]'));
    assert.equal(errors.length, 0, errors.map((e) => e.message).join("\n"));
    click(doc, '[data-act="toapply"]');
    const confirm = doc.querySelector("#confirm");
    confirm.checked = true;
    confirm.dispatchEvent(new w.Event("change", { bubbles: true }));
    const before = w.YakriWorkflow.stockFor(w.YakriRepository.get(), "1").find(
      (r) => r.code === "643900710",
    ).qty;
    click(doc, '[data-act="apply"]');
    await settle();
    assert.ok(doc.body.textContent.includes("품목 재고를 바꿨어요"));
    assert.equal(
      w.YakriWorkflow.stockFor(w.YakriRepository.get(), "1").find(
        (r) => r.code === "643900710",
      ).qty,
      36,
    );
    click(doc, '[data-act="undo"]');
    await settle();
    assert.equal(
      w.YakriWorkflow.stockFor(w.YakriRepository.get(), "1").find(
        (r) => r.code === "643900710",
      ).qty,
      before,
    );
    assert.equal(errors.length, 0, errors.map((e) => e.message).join("\n"));
  } finally {
    dom.window.close();
  }
});
test("generated terminal setting changes survive rendering and persist", async () => {
  const { dom, w, doc, errors } = await open("terminal");
  try {
    click(doc, '[data-go="set"]');
    const prior = doc
      .querySelector('[data-set="sound"]')
      .getAttribute("aria-pressed");
    click(doc, '[data-set="sound"]');
    await settle();
    assert.notEqual(
      doc.querySelector('[data-set="sound"]').getAttribute("aria-pressed"),
      prior,
    );
    assert.equal(w.YakriRepository.get().settings["1"].sound, false);
    click(doc, '[data-presentation-settings="hours"]');
    const form = doc.querySelector(".presentationDialog");
    form.elements.open.value = "10:00";
    form.elements.close.value = "23:00";
    form.dispatchEvent(
      new w.Event("submit", { bubbles: true, cancelable: true }),
    );
    await settle();
    assert.equal(w.YakriRepository.get().pharmacies[0].hours, "10:00 ~ 23:00");
    assert.equal(errors.length, 0);
  } finally {
    dom.window.close();
  }
});
test("generated patient opens home, selects a product and completes a synthetic checkout", async () => {
  const { dom, w, doc, errors } = await open("patient");
  try {
    click(doc, '[data-act="guest"]');
    await settle();
    assert.ok(
      doc.querySelector('[data-cat="exam"]'),
      doc.querySelector("#scr")?.textContent,
    );
    click(doc, '[data-cat="exam"]');
    const product = doc.querySelector('[data-prod="2"]');
    assert.ok(product);
    product.click();
    const buy = doc.querySelector('[data-act="buynow"]');
    assert.ok(buy);
    buy.click();
    click(doc, '[data-act="pay"]');
    await settle();
    assert.equal(w.YakriRepository.get().patient.prefs.orders.length, 1);
    assert.equal(errors.length, 0, errors.map((e) => e.message).join("\n"));
  } finally {
    dom.window.close();
  }
});

test("a withdrawn answer can be sent again with identical choices", async () => {
  const { dom, w, doc, errors } = await open("terminal");
  try {
    await w.YakriRepository.change((state) =>
      w.YakriWorkflow.send(state, {
        groupId: "again",
        pharmacies: [{ id: 1, name: "합성약국" }],
        items: [{ code: "643900710", name: "아모잘탄정 5/50mg" }],
      }),
    );
    click(doc, "[data-sel]");
    click(doc, '[data-ans$=":available"]');
    click(doc, '[data-act="send"]');
    await settle();
    assert.equal(w.YakriRepository.get().inquiries[0].status, "sent");
    click(doc, '[data-act="retract"]');
    await settle();
    click(doc, '[data-ans$=":available"]');
    click(doc, '[data-act="send"]');
    await settle();
    assert.equal(w.YakriRepository.get().inquiries[0].status, "sent");
    assert.equal(Object.keys(w.YakriRepository.get().requests).length, 2);
    assert.equal(errors.length, 0, errors.map((e) => e.message).join("\n"));
  } finally {
    dom.window.close();
  }
});
