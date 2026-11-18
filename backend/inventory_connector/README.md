# Step 1 synthetic inventory connector

Actual pharmacy/vendor data is not used. MySQL is a demonstration DBMS, not an assertion about Korean pharmacy products. Existing YakRi Supabase/PostgreSQL remains unchanged.

## Local run

```sh
cd backend/inventory_connector
python3 setup_local.py
docker compose --env-file "$HOME/.yakri/inventory-demo.env" up -d --build --wait
node --test handler.test.mjs
python3 verify_local.py
```

The env file is outside Git with mode600; never paste its values. `verify_local.py` requires the existing **local** `supabase_db_backend` with migrations applied. It uses rollback-only synthetic identities/catalog fixtures. It does not contact production.

API: `GET /v1/pharmacies/11111111-1111-4111-8111-111111111111/inventory`, server-side `X-Inventory-Key`. GET `/health` contains no stock. Only this synthetic pharmacy is allowed. Key omission401, other pharmacy403, unsupported methods405. MySQL has no published host port; gateway binds127.0.0.1:8799; reader has SELECT only. Never expose MySQL publicly. Restart preserves the container's data; recreating synthetic containers resets it. Seed as_of is initial creation time and becomes stale intentionally.

## Connecting the Edge function

`inventory-source` requires normal YakRi bearer authentication, confirmed profile, live session, and an explicit approved inventory assignment. It fetches a **preview**, never commits stock. `inventory_commit` is a separate authenticated user confirmation.

Server-only settings: `INVENTORY_CONNECTOR_URL`, `INVENTORY_CONNECTOR_KEY`. In local testing only, `INVENTORY_LOCAL_TEST=true` allows the listed loopback/compose hosts (e.g. `http://host.docker.internal:8799`). For deployment use a controlled HTTPS gateway; deployed Supabase cannot access this Mac's loopback. No public tunnel or production secret was created in this change.

The migration is `20261117064746_pharmacy_inventory_step1.sql`; tests are `backend/supabase/tests/pharmacy_inventory_step1.sql`. Production migration (20261117064746) and inventory-source v1 deploy are complete as of2026-11-17. External HTTPS connector configuration and actual approved-staff app/browser CSV E2E remain pending. The MySQL UI is off by default; enable the explicit development flags only in a controlled demo. The current test verifies real MySQL HTTP output + local DB RPCs in separate stages, not an HTTP Edge-auth end-to-end run.

## Data and limits

CSV and gateway share exact official code/full name, quantity integer0..1e9, explicit unit and timezone-aware `as_of`. Max500 rows/1MB per preview. No fuzzy matching, no package conversion, no patient data, no automatic patient-facing replies. Missing rows preserve existing stock. MySQL field values are synthetic. Source `mysql_demo` must remain visible.

Review [research and rollout boundary](../../docs/reports/PHARMACY_INVENTORY_INTEGRATION_RESEARCH_2026-11-17.md) before actual vendor integration.


## Real Auth / browser CSV verification

`scripts/qa_inventory_local.py setup` creates localhost-only synthetic users/catalog/assignments and a temporary Vite QA entry point. First write local CLI status privately to `/private/tmp/yakri-local-stack.json` (mode600); never print those credentials. Serve the portal only on127.0.0.1:4187, open the printed QA URL, choose `/private/tmp/yakri-inventory-ui.csv` and confirm explicitly. This tests the real inventory component/repository and local Auth/REST, not the full staff login/navigation flow. Run the script with `cleanup` afterward; it removes only its generated fixture IDs and temporary page/CSV. Never commit that temporary entry point, which contains only the synthetic local login. No hosted project is accepted by the script. [Latest verification and limits](../../docs/reports/INVENTORY_CSV_FLOW_2026-11-17.md).


## HTTPS gateway adapter hardening (2026-11-17)

`inventory-source/connector.ts` is the vendor-independent **read-only transport**.
The deployed handler deliberately still requests `source: mysql_demo`; a response
marked `vendor_api` is rejected there. A future vendor source must first receive
its own DB source kind, contract, user-visible label and approval. It is never
silently stored as CSV or mock data.

Required server-only settings for the existing mock source:

- `INVENTORY_CONNECTOR_URL`: HTTPS origin only, no path/query/credentials/fragment;
  port443 only. The gateway route is constructed by the server.
- `INVENTORY_CONNECTOR_KEY`: at least32 characters, no newline. It is never a
  frontend environment variable and is sent only in `X-Inventory-Key`.
- `INVENTORY_CONNECTOR_PHARMACY_ID`: one exact UUID authorized at this gateway.
  A different requested pharmacy fails before any network request.
- `INVENTORY_CONNECTOR_ALLOWED_HOSTS`: comma-separated exact gateway hostnames
  controlled by the deployment operator, without wildcards or URLs.
- Local development only: `INVENTORY_LOCAL_TEST=true` allows HTTP solely for
  the existing explicit compose/loopback host list, not arbitrary HTTP hosts.

Response envelope (the existing Node connector now includes the binding):

```json
{"source":"mysql_demo","pharmacy_id":"11111111-1111-4111-8111-111111111111","rows":[{"product_code":"synthetic-product-001","display_name":"합성 검증 약품 10mg","quantity":"12","unit":"정","as_of":"2026-11-17T00:00:00Z"}]}
```

Only these envelope/row keys are allowed. Unknown/patient fields, wrong pharmacy
or source, duplicates, empty/over500 rows, invalid integer quantities, missing
units and timezone-free timestamps fail closed. Exact official catalog matching,
staleness, conflicts and user confirmation remain enforced by the existing SQL
preview/commit. No stock is committed by fetching the gateway.

The transport denies redirects, non-JSON, credentials in URLs, private/reserved
DNS results, and more than1MB even when Content-Length is absent or false.
A6-second abort budget includes DNS, request and body read. The host allowlist is
operator-controlled, not client input. **The operator must control the gateway
and its DNS and apply an outbound network policy**: resolving once and validating
addresses does not by itself eliminate DNS-rebinding races during fetch's later
resolution. Do not treat this code as an unrestricted URL-fetch proxy.

Authorization is rechecked after fetching, before preview creation. The existing
SQL function rechecks current assignment/live session transactionally, so an
assignment revoked while the gateway is responding cannot create/commit stock.
No production gateway URL/key/settings were installed by this change.

Reproduce:

```sh
deno test backend/supabase/functions/inventory-source/handler_test.ts backend/supabase/functions/inventory-source/connector_test.ts
deno check backend/supabase/functions/inventory-source/index.ts
node --test backend/inventory_connector/handler.test.mjs
```

Real vendor activation still requires written scope, real payload samples and
code/unit mapping, source schema/contract, controlled HTTPS hosting, per-pharmacy
key provisioning/rotation/revocation, and actual authenticated end-to-end QA.


## Reviewed printed-stock OCR -> local Auth/RPC verification

`python3 scripts/inventory/verify_printed_ocr_local.py` reuses the localhost-only
fixture above and consumes the separately measured controlled OCR output at
`data/samples/printed_inventory_20261117/web_ocr_metrics.json`. It verifies the
image SHA-256 before use. Unknown raw OCR codes and missing stock timestamps are
rejected. The operator explicitly maps the two synthetic image IDs/names to the
generated local catalog entries, translates the units to 정/캡슐, and supplies a
stock timestamp; this is a declared manual edit, not product inference.

Observed on2026-11-17: real GoTrue password login, authorized RPC preview2 with
stockstill0, explicit commit2, list12정/0캡슐 with CSV provenance/version1,
reimport no-op0, unchanged versions and foreign-pharmacy403. The generated local
user/catalog/pharmacy/stock/batches and credential-bearing temporary HTML were
cleaned in `finally`. Report: `output/qa/inventory_ocr_rpc_20261117.json`.

This does **not** validate browser/native UI end-to-end, actual pharmacy stock,
automatic foreign-code mapping or vendor connectivity. Recognition measurement
and controlled-image limitations are recorded separately in the OCR metrics.


## Hardened Edge rollout

The hardened `inventory-source` function was deployed to the existing project on
2026-11-17: **version2 ACTIVE**. Existing handler-based authentication remains in
place (`verify_jwt=false` with `getUser` plus live-session/assignment RPC checks).
Actual public probes returned missing-auth401 and invalid-session403. No vendor
URL, key, new connector configuration, schema, pharmacy approvals or stock was
changed. An authorized production-staff request reaching unconfigured503 was not
retested in this rollout; do not infer authenticated E2E from these probes.
