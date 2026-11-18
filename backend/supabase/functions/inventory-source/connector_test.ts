import {
  type ConnectorConfig,
  type ConnectorTransport,
  isPublicConnectorAddress,
  readConnectorInventory,
  validateConnectorPayload,
} from "./connector.ts";
const id = "11111111-1111-4111-8111-111111111111";
const other = "22222222-2222-4222-8222-222222222222";
const row = {
  product_code: "synthetic-product-001",
  display_name: "합성 검증 약품 10mg",
  quantity: "12",
  unit: "정",
  as_of: "2026-11-17T00:00:00Z",
};
function config(changes: Partial<ConnectorConfig> = {}): ConnectorConfig {
  return {
    url: "https://gateway.yakri.co.kr",
    key: "synthetic-test-key-not-a-production-secret",
    pharmacyId: id,
    allowedHosts: ["gateway.yakri.co.kr"],
    source: "mysql_demo",
    ...changes,
  };
}
function payload(changes: Record<string, unknown> = {}) {
  return { source: "mysql_demo", pharmacy_id: id, rows: [row], ...changes };
}
function transport(body: unknown = payload()): ConnectorTransport {
  return {
    fetch: (() => Promise.resolve(Response.json(body))) as typeof fetch,
    resolve: () => Promise.resolve(["8.8.8.8", "2001:4860:4860::8888"]),
  };
}
async function rejects(action: () => unknown | Promise<unknown>) {
  try {
    await action();
  } catch {
    return;
  }
  throw Error("expected rejection");
}
Deno.test("gateway emits a scoped read-only request and normalizes only quantity", async () => {
  const t = transport();
  t.fetch = ((url, options) => {
    if (
      String(url) !==
        `https://gateway.yakri.co.kr/v1/pharmacies/${id}/inventory` ||
      options?.method !== "GET" || options.redirect !== "error" ||
      new Headers(options.headers).get("X-Inventory-Key") !== config().key ||
      options.body !== undefined
    ) throw Error("request contract");
    return Promise.resolve(
      Response.json(payload({ rows: [{ ...row, quantity: 12 }] })),
    );
  }) as typeof fetch;
  const result = await readConnectorInventory(config(), id, t);
  if (
    result.length !== 1 || result[0].quantity !== "12" ||
    result[0].display_name !== row.display_name
  ) throw Error("rows");
});
Deno.test("vendor adapter can validate a future vendor source without relabeling it", async () => {
  await readConnectorInventory(
    config({ source: "vendor_api" }),
    id,
    transport(payload({ source: "vendor_api" })),
  );
  await rejects(() =>
    readConnectorInventory(
      config(),
      id,
      transport(payload({ source: "vendor_api" })),
    )
  );
});
Deno.test("configuration denies arbitrary scopes hosts protocols credentials and paths before fetch", async () => {
  let called = false;
  const t = transport();
  t.fetch = (() => {
    called = true;
    throw Error("must not fetch");
  }) as typeof fetch;
  for (
    const c of [
      config({ pharmacyId: other }),
      config({ key: "short" }),
      config({ key: "a".repeat(32) + "\r\nInjected: value" }),
      config({ url: "http://gateway.yakri.co.kr" }),
      config({ url: "https://user:password@gateway.yakri.co.kr" }),
      config({ url: "https://gateway.yakri.co.kr?token=x" }),
      config({ url: "https://gateway.yakri.co.kr/#fragment" }),
      config({ url: "https://gateway.yakri.co.kr/arbitrary" }),
      config({ url: "https://gateway.yakri.co.kr:444" }),
      config({ allowedHosts: ["other.yakri.co.kr"] }),
      config({ url: "https://127.0.0.1", allowedHosts: ["127.0.0.1"] }),
      config({
        url: "https://metadata.internal",
        allowedHosts: ["metadata.internal"],
      }),
    ]
  ) await rejects(() => readConnectorInventory(c, id, t));
  if (called) throw Error("unsafe request escaped");
});
Deno.test("only explicit local switch allows exact local compose hosts", async () => {
  const t = transport();
  t.resolve = () => {
    throw Error("local DNS should not be consulted");
  };
  await readConnectorInventory(
    config({
      url: "http://inventory-connector:8799",
      allowedHosts: [],
      localTest: true,
    }),
    id,
    t,
  );
  await rejects(() =>
    readConnectorInventory(
      config({ url: "http://inventory-connector:8799" }),
      id,
      t,
    )
  );
  await rejects(() =>
    readConnectorInventory(
      config({ url: "http://evil.co.kr", localTest: true }),
      id,
      t,
    )
  );
});
Deno.test("private mixed DNS results and DNS failure never receive the key", async () => {
  for (
    const addresses of [
      [],
      ["127.0.0.1"],
      ["8.8.8.8", "169.254.169.254"],
      ["::1"],
      ["fc00::1"],
      ["::ffff:127.0.0.1"],
    ]
  ) {
    let called = false;
    const t = transport();
    t.resolve = () => Promise.resolve(addresses);
    t.fetch = (() => {
      called = true;
      throw Error("must not fetch");
    }) as typeof fetch;
    await rejects(() => readConnectorInventory(config(), id, t));
    if (called) throw Error("private address escaped");
  }
});
Deno.test("reserved and public address classifier", () => {
  for (
    const ip of [
      "0.0.0.0",
      "10.0.0.1",
      "100.64.0.1",
      "172.16.0.1",
      "192.168.1.1",
      "198.18.0.1",
      "192.0.2.1",
      "198.51.100.1",
      "203.0.113.1",
      "224.0.0.1",
      "999.1.1.1",
      "2001:db8::1",
      "2002:7f00:1::",
      "fe80::1",
    ]
  ) {
    if (isPublicConnectorAddress(ip)) {
      throw Error(`reserved classified public: ${ip}`);
    }
  }
  for (
    const ip of [
      "8.8.8.8",
      "1.1.1.1",
      "2001:4860:4860::8888",
      "2606:4700:4700::1111",
    ]
  ) {
    if (!isPublicConnectorAddress(ip)) {
      throw Error("public classified reserved");
    }
  }
});
Deno.test("pharmacy/source/extra private fields and malformed rows are rejected", async () => {
  for (
    const body of [
      null,
      [],
      payload({ pharmacy_id: other }),
      payload({ source: "csv" }),
      payload({ patient: "not-allowed" }),
      payload({ rows: [] }),
      payload({ rows: Array(501).fill(row) }),
      payload({ rows: [row, row] }),
      payload({ rows: [{ ...row, patient_name: "not-allowed" }] }),
      payload({ rows: [{ ...row, quantity: -1 }] }),
      payload({ rows: [{ ...row, quantity: 1.5 }] }),
      payload({ rows: [{ ...row, quantity: "1e2" }] }),
      payload({ rows: [{ ...row, quantity: "1,000" }] }),
      payload({ rows: [{ ...row, quantity: "1000000001" }] }),
      payload({ rows: [{ ...row, quantity: null }] }),
      payload({ rows: [{ ...row, unit: "" }] }),
      payload({ rows: [{ ...row, product_code: " code " }] }),
      payload({ rows: [{ ...row, display_name: "line\nbreak" }] }),
      payload({ rows: [{ ...row, as_of: "2026-11-17" }] }),
      payload({ rows: [{ ...row, as_of: "2026-99-99T00:00:00Z" }] }),
    ]
  ) await rejects(() => validateConnectorPayload(body, id, "mysql_demo"));
});
Deno.test("bounded body handles lying length and malformed UTF8 without using RPC", async () => {
  for (
    const response of [
      new Response("{}", { headers: { "content-type": "text/html" } }),
      new Response("{}", {
        status: 503,
        headers: { "content-type": "application/json" },
      }),
      new Response("{}", {
        headers: {
          "content-type": "application/json",
          "content-length": "1048577",
        },
      }),
      new Response("x".repeat(1048577), {
        headers: { "content-type": "application/json", "content-length": "10" },
      }),
      new Response(new Uint8Array([0xc3, 0x28]), {
        headers: { "content-type": "application/json" },
      }),
    ]
  ) {
    const t = transport();
    t.fetch = (() => Promise.resolve(response)) as typeof fetch;
    await rejects(() => readConnectorInventory(config(), id, t));
  }
});
Deno.test("timeout covers DNS before the request starts", async () => {
  const t = transport();
  t.timeoutMs = 5;
  t.resolve = () => new Promise(() => {});
  t.fetch = (() => {
    throw Error("must not reach network");
  }) as typeof fetch;
  await rejects(() => readConnectorInventory(config(), id, t));
});
Deno.test("request timeout aborts fetch and does not return partial rows", async () => {
  const t = transport();
  t.timeoutMs = 5;
  t.fetch = ((_url, options) =>
    new Promise((_resolve, reject) => {
      options?.signal?.addEventListener(
        "abort",
        () => reject(Error("aborted")),
        { once: true },
      );
    })) as typeof fetch;
  await rejects(() => readConnectorInventory(config(), id, t));
});

Deno.test("timeout also covers a stalled response stream without content length", async () => {
  const t = transport();
  t.timeoutMs = 5;
  t.fetch = (() =>
    Promise.resolve(
      new Response(
        new ReadableStream({
          start(controller) {
            controller.enqueue(new TextEncoder().encode('{"source":'));
          },
        }),
        { headers: { "content-type": "application/json" } },
      ),
    )) as typeof fetch;
  await rejects(() => readConnectorInventory(config(), id, t));
});
