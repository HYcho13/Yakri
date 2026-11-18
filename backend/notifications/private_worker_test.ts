import {
  buildPrivateRpc,
  runConfiguredPrivateWorker,
} from "./private_worker.ts";
function assert(value: unknown, message = "assertion failed"): asserts value {
  if (!value) throw new Error(message);
}
const ref = "abcdefghijklmnopqrst";
const base = `https://${ref}.supabase.co`;
Deno.test("disabled worker does not fetch or inspect server configuration", async () => {
  let calls = 0;
  const result = await runConfiguredPrivateWorker(() => undefined, () => {
    calls++;
    throw Error("unexpected");
  });
  assert(result.status === "not_configured" && calls === 0);
});
Deno.test("project host, scheme, key and RPC operation are strictly limited", async () => {
  for (
    const url of [
      "http://abcdefghijklmnopqrst.supabase.co",
      "https://example.com",
      `${base}/other`,
      `${base}?x=1`,
      "https://abc@abcdefghijklmnopqrst.supabase.co",
    ]
  ) {
    let failed = false;
    try {
      buildPrivateRpc(url, ref, "sb_secret_synthetic");
    } catch {
      failed = true;
    }
    assert(failed);
  }
  let called = 0;
  const client = buildPrivateRpc(base, ref, "sb_secret_synthetic", () => {
    called++;
    throw Error("unexpected");
  });
  let rejected = false;
  try {
    await client.rpc("../admin");
  } catch {
    rejected = true;
  }
  assert(rejected && called === 0);
});
Deno.test("new secret uses apikey only, legacy JWT uses apikey and bearer", async () => {
  for (
    const secret of ["sb_secret_synthetic", "eyJsynthetic.payload.signature"]
  ) {
    let headers: Headers | undefined;
    let redirect: RequestRedirect | undefined;
    const client = buildPrivateRpc(base, ref, secret, (_url, options) => {
      headers = new Headers(options?.headers);
      redirect = options?.redirect;
      return Promise.resolve(
        new Response("[]", {
          status: 200,
          headers: { "content-type": "application/json" },
        }),
      );
    });
    const result = await client.rpc("staff_push_worker_claim_jobs", {
      max_jobs: 1,
    });
    assert(Array.isArray(result.data) && !result.error);
    assert(headers?.get("apikey") === secret && redirect === "error");
    assert(
      secret.startsWith("sb_secret_")
        ? !headers?.has("authorization")
        : headers?.get("authorization") === `Bearer ${secret}`,
    );
  }
});
Deno.test("oversized server response is rejected", async () => {
  const client = buildPrivateRpc(
    base,
    ref,
    "sb_secret_synthetic",
    () => Promise.resolve(new Response("x".repeat(1048577))),
  );
  const result = await client.rpc("staff_push_worker_targets", {});
  assert(result.error === true && result.data === null);
});
