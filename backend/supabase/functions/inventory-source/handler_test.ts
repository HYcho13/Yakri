import { handleInventorySource, type InventorySourceDeps } from "./handler.ts";
const id = "11111111-1111-4111-8111-111111111111";
function request(body: unknown = { pharmacy_id: id }, auth = true) {
  return new Request("http://localhost/inventory-source", {
    method: "POST",
    headers: auth ? { authorization: "Bearer synthetic" } : {},
    body: JSON.stringify(body),
  });
}
const deps = (): InventorySourceDeps => ({
  authorize: () => Promise.resolve(),
  fetchRows: () => Promise.resolve([{ product_code: "synthetic" }]),
  prepare: () => Promise.resolve({ batch_id: "preview-only" }),
});
Deno.test("missing auth never reaches connector", async () => {
  const d = deps();
  d.fetchRows = () => {
    throw Error("must not fetch");
  };
  if ((await handleInventorySource(request({}, false), d)).status !== 401) {
    throw Error("auth");
  }
});
Deno.test("unauthorized pharmacy never reaches connector", async () => {
  const d = deps();
  d.authorize = () => {
    throw Error("denied");
  };
  d.fetchRows = () => {
    throw Error("must not fetch");
  };
  if ((await handleInventorySource(request(), d)).status !== 403) {
    throw Error("scope");
  }
});
Deno.test("client cannot supply host SQL or keys", async () => {
  if (
    (await handleInventorySource(
      request({ pharmacy_id: id, url: "http://private", sql: "SELECT secret" }),
      deps(),
    )).status !== 400
  ) throw Error("input");
});
Deno.test("connector failure is sanitized", async () => {
  const d = deps();
  d.fetchRows = () => {
    throw Error("sensitive DB password");
  };
  const r = await handleInventorySource(request(), d);
  if (r.status !== 503 || (await r.text()).includes("password")) {
    throw Error("leak");
  }
});
Deno.test("connector row limit enforced", async () => {
  const d = deps();
  d.fetchRows = () => Promise.resolve(Array(501).fill({}));
  if ((await handleInventorySource(request(), d)).status !== 502) {
    throw Error("limit");
  }
});
Deno.test("successful source returns an uncommitted preview", async () => {
  const r = await handleInventorySource(request(), deps());
  if (r.status !== 200 || (await r.json()).batch_id !== "preview-only") {
    throw Error("preview");
  }
});
Deno.test("GET unsupported", async () => {
  if (
    (await handleInventorySource(new Request("http://localhost"), deps()))
      .status !== 405
  ) throw Error("method");
});
Deno.test("revoked assignment after network fetch does not prepare any preview", async () => {
  const d = deps();
  let checks = 0, prepared = false;
  d.authorize = () => {
    if (++checks === 2) throw Error("revoked");
    return Promise.resolve();
  };
  d.prepare = () => {
    prepared = true;
    return Promise.resolve({});
  };
  const response = await handleInventorySource(request(), d);
  if (response.status !== 403 || prepared || checks !== 2) {
    throw Error("revoked assignment");
  }
});
Deno.test("invalid UUID is rejected before authorization", async () => {
  const d = deps();
  let called = false;
  d.authorize = () => {
    called = true;
    return Promise.resolve();
  };
  const response = await handleInventorySource(
    request({ pharmacy_id: "-".repeat(36) }),
    d,
  );
  if (response.status !== 400 || called) throw Error("UUID validation");
});
