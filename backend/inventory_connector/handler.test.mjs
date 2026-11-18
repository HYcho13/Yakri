import { createServer } from "node:http";
import { test } from "node:test";
import assert from "node:assert/strict";
import { inventoryHandler } from "./handler.mjs";
const pharmacyId = "11111111-1111-4111-8111-111111111111";
const key = "synthetic-test-key-never-production-0000";
test("gateway authenticates, scopes, sanitizes, and marks synthetic source", async (t) => {
  let fail = false;
  const server = createServer(
    inventoryHandler({
      key,
      pharmacyId,
      readRows: async () => {
        if (fail) throw Error("private details");
        return [{ quantity: "3" }];
      },
    }),
  );
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;
  const path = `/v1/pharmacies/${pharmacyId}/inventory`;
  assert.equal((await fetch(base + path)).status, 401);
  assert.equal(
    (await fetch(
      base + "/v1/pharmacies/22222222-2222-4222-8222-222222222222/inventory",
      { headers: { "X-Inventory-Key": key } },
    )).status,
    403,
  );
  const r = await fetch(base + path, { headers: { "X-Inventory-Key": key } });
  assert.equal(r.status, 200);
  const payload = await r.json();
  assert.equal(payload.source, "mysql_demo");
  assert.equal(payload.pharmacy_id, pharmacyId);
  fail = true;
  const error = await fetch(base + path, {
    headers: { "X-Inventory-Key": key },
  });
  assert.equal(error.status, 503);
  assert.equal((await error.text()).includes("private"), false);
});

test("gateway exposes no write method, arbitrary URL, empty/oversized stock or private error", async (t) => {
  let reads = 0;
  let rows = [{ quantity: "3" }];
  const server = createServer(
    inventoryHandler({
      key,
      pharmacyId,
      readRows: async () => {
        reads++;
        return rows;
      },
    }),
  );
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;
  const path = `/v1/pharmacies/${pharmacyId}/inventory`;
  const headers = { "X-Inventory-Key": key };
  assert.equal(
    (await fetch(base + path, { method: "POST", headers })).status,
    405,
  );
  assert.equal(
    (await fetch(base + path + "?sql=DROP", { headers })).status,
    404,
  );
  assert.equal(reads, 0);
  for (
    const value of [[], Array(501).fill({}), [{
      display_name: "x".repeat(1048577),
    }]]
  ) {
    rows = value;
    assert.equal((await fetch(base + path, { headers })).status, 422);
  }
});
