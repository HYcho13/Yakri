import { PGlite } from "../../apps/pharmacy_portal/node_modules/@electric-sql/pglite/dist/index.js";
import { readFile } from "node:fs/promises";
import assert from "node:assert/strict";
const db = new PGlite();
const root = new URL("../../", import.meta.url);
const read = (p) => readFile(new URL(p, root), "utf8");
// Minimal local schema: session/scope stubs deliberately stand in for existing,
// separately tested authorization. The migration and workflow operations are real PostgreSQL.
await db.exec(`
create role anon; create role authenticated;
create schema auth; create schema yakri_private; create schema extensions;
create table auth.users(id uuid primary key);
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('test.actor',true),'')::uuid $$;
create function extensions.digest(text,text) returns bytea language sql immutable as $$select decode(md5($1),'hex')$$;
create table public.pharmacies(id uuid primary key);
create table public.medicines(product_code text primary key,display_name text,discontinued_at timestamptz);
create table public.demo_inquiries(id uuid primary key default gen_random_uuid(),patient_id uuid,pharmacy_id uuid references public.pharmacies,pharmacy_name text,
medicine_items jsonb,status text default 'queued',created_at timestamptz default now(),expires_at timestamptz default now()+interval '30 minutes',received_at timestamptz,
response_items jsonb default '[]',responded_at timestamptz,response_expires_at timestamptz,responded_by uuid);
create function public.require_demo_operator() returns void language plpgsql as $$begin if auth.uid() is null then raise exception 'no_session' using errcode='42501';end if;end$$;
create function public.can_handle_pharmacy(uuid) returns boolean language sql stable as $$select $1::text=current_setting('test.pharmacy',true) and auth.uid() is not null$$;
create function public.inventory_access(uuid) returns boolean language plpgsql as $$begin if not public.can_handle_pharmacy($1) then raise exception 'scope' using errcode='42501';end if;return true;end$$;
`);
let original = await read(
  "backend/supabase/migrations/20261117064746_pharmacy_inventory_step1.sql",
);
await db.exec(
  original.slice(
    original.indexOf("create table yakri_private.inventory_batches("),
    original.indexOf("create function public.inventory_pharmacies()"),
  ),
);
await db.exec(
  await read(
    "backend/supabase/migrations/20261016050043_demo_consultation_response.sql",
  ),
);
await db.exec(
  await read(
    "backend/supabase/migrations/20261210100000_terminal_workflow.sql",
  ),
);
await db.exec(
  await read(
    "backend/supabase/migrations/20261211070000_terminal_assigned_scope.sql",
  ),
);
const actor = "11111111-1111-4111-8111-111111111111",
  ph = "22222222-2222-4222-8222-222222222222",
  other = "33333333-3333-4333-8333-333333333333";
await db.query(
  `select set_config('test.actor',$1,false),set_config('test.pharmacy',$2,false)`,
  [actor, ph],
);
await db.query("insert into auth.users values($1)", [actor]);
await db.query("insert into public.pharmacies values($1),($2)", [ph, other]);
await db.exec(
  `insert into public.medicines values('A','시연정 5mg',null),('B','시연캡슐 10mg',null);`,
);
const rpc = async (sql, values = []) =>
  (await db.query(sql, values)).rows[0]?.result;
const q = (
  await db.query(
    `insert into public.demo_inquiries(patient_id,pharmacy_id,pharmacy_name,medicine_items) values($1,$2,'합성약국','[{"displayName":"시연정 5mg"},{"displayName":"시연캡슐 10mg"}]') returning id`,
    [actor, ph],
  )
).rows[0].id;
const action = (act, details = {}, key = act) =>
  rpc("select public.terminal_response_action($1,$2,$3,$4::jsonb) result", [
    q,
    act,
    key,
    JSON.stringify(details),
  ]);
const reply = {
  statuses: ["available", "consultation_possible"],
  valid_minutes: 60,
  memo_codes: [0, 3],
};
await assert.rejects(
  action("respond", { ...reply, statuses: ["available"] }, "bad"),
);
await assert.rejects(
  action("respond", { ...reply, memo_codes: [0, 0] }, "duplicate-memos"),
);
await assert.rejects(
  action("extend", { patient_name: "forbidden" }, "unknown-fields"),
);
await action("respond", reply);
assert.equal((await action("respond", reply)).already_applied, true);
await assert.rejects(action("respond", { ...reply, valid_minutes: 15 }));
let row = (
  await db.query("select * from public.demo_inquiries where id=$1", [q])
).rows[0];
assert.equal(
  Date.parse(row.response_expires_at) - Date.parse(row.responded_at),
  3600000,
);
assert.deepEqual(row.response_memos, [0, 3]);
await action("extend");
await action("withdraw");
row = (await db.query("select * from public.demo_inquiries where id=$1", [q]))
  .rows[0];
assert.equal(row.status, "received");
assert.deepEqual(row.response_items, []);
await action("respond", reply, "second");
await db.query(`select public.terminal_intake($1,30,false)`, [ph]);
await assert.rejects(
  db.query(`insert into public.demo_inquiries(pharmacy_id) values($1)`, [ph]),
);
assert.equal(
  (await rpc("select public.terminal_intake($1) result", [ph])).receiving,
  false,
);
await db.query(
  `update yakri_private.terminal_intake set pause_until=now()-interval '1 second'`,
);
assert.equal(
  (await rpc("select public.terminal_intake($1) result", [ph])).receiving,
  true,
);
await assert.rejects(
  db.query(`select public.terminal_intake($1,0,true)`, [other]),
);
const stock = (qty = 12) => [
  {
    product_code: "A",
    display_name: "시연정 5mg",
    quantity: String(qty),
    unit: "정",
    as_of: new Date().toISOString(),
  },
];
const prep = (rows) =>
  rpc("select public.inventory_prepare($1,$2::jsonb) result", [
    ph,
    JSON.stringify(rows),
  ]);
const commit = (id) => rpc("select public.inventory_commit($1) result", [id]);
const revert = (id) => rpc("select public.inventory_revert($1) result", [id]);
let p = await prep(stock());
assert.ok(p.batch_id);
await commit(p.batch_id);
assert.equal((await commit(p.batch_id)).already_applied, true);
const first = p.batch_id;
p = await prep(stock(15));
const second = p.batch_id;
await commit(second);
assert.equal((await revert(second)).reverted_count, 1);
assert.equal(
  (
    await db.query(
      `select quantity from yakri_private.pharmacy_inventory where product_code='A'`,
    )
  ).rows[0].quantity,
  12,
);
assert.equal((await revert(first)).skipped_codes.length, 1);
p = await prep(stock(20));
await commit(p.batch_id);
let version = (
  await db.query(
    `select version from yakri_private.pharmacy_inventory where product_code='A'`,
  )
).rows[0].version;
await assert.rejects(
  db.query(`select public.inventory_adjust($1,'A',$2,30,3,'실사')`, [
    other,
    version,
  ]),
);
await assert.rejects(
  db.query(`select public.inventory_adjust($1,'A',$2,30,3,'실사')`, [
    ph,
    version - 1,
  ]),
);
await db.query(`select public.inventory_adjust($1,'A',$2,30,3,'실사')`, [
  ph,
  version,
]);
assert.equal((await revert(p.batch_id)).skipped_codes.length, 1);
assert.equal(
  (await prep(stock().map((r) => ({ ...r, unit: "상자" })))).batch_id,
  null,
);
const a = await prep(stock(31)),
  b = await prep(stock(32));
await commit(a.batch_id);
await assert.rejects(commit(b.batch_id));
p = await prep(stock(33));
await db.query(
  `update yakri_private.inventory_batches set expires_at=now()-interval '1 second' where id=$1`,
  [p.batch_id],
);
await assert.rejects(commit(p.batch_id));
await db.query(`select set_config('test.actor','',false)`);
await assert.rejects(action("withdraw", {}, "outsider"));
const privileges = await db.query(
  `select has_table_privilege('authenticated','yakri_private.inventory_history','select') allowed,has_function_privilege('anon','public.terminal_response_action(uuid,text,text,jsonb)','execute') rpc`,
);
assert.equal(privileges.rows[0].allowed, false);
assert.equal(privileges.rows[0].rpc, false);
await db.close();
console.log(
  "PostgreSQL workflow fixture passed: manual replies, idempotency, intake, scope, imports, conflicts, reasoned adjustment, safe undo, expiry, privileges.",
);
