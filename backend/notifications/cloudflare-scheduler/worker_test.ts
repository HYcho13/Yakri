import worker, { runPatientScheduled, runScheduled } from "./worker.mjs";
function assert(x: unknown): asserts x {
  if (!x) throw Error("assertion failed");
}
Deno.test("disabled and unconfigured scheduler never calls network", async () => {
  let count = 0;
  const mock = () => {
    count++;
    throw Error("unexpected");
  };
  assert(await runScheduled({}, mock) === "disabled");
  assert(
    await runScheduled({ STAFF_PUSH_SCHEDULER_ENABLED: "true" }, mock) ===
      "not_configured",
  );
  assert(count === 0 && worker.fetch().status === 404);
});
Deno.test("scheduled call uses fixed project HTTPS, no body, no redirects", async () => {
  const ref = "abcdefghijklmnopqrst", secret = "S".repeat(43);
  let url = "", options: RequestInit | undefined;
  const status = await runScheduled({
    STAFF_PUSH_SCHEDULER_ENABLED: "true",
    STAFF_PUSH_SUPABASE_PROJECT_REF: ref,
    STAFF_PUSH_SCHEDULER_SECRET: secret,
  }, (input: RequestInfo | URL, init?: RequestInit) => {
    url = String(input);
    options = init;
    return Promise.resolve(new Response(null, { status: 200 }));
  });
  assert(
    status === "invoked" &&
      url === `https://${ref}.supabase.co/functions/v1/staff-push-worker`,
  );
  assert(
    options?.method === "POST" && options?.redirect === "error" &&
      !options?.body,
  );
  assert(
    new Headers(options?.headers).get("authorization") === `Bearer ${secret}`,
  );
});
Deno.test("scheduled event holds its work until completion", async () => {
  let work: Promise<void> | undefined;
  worker.scheduled({}, {}, {
    waitUntil(promise: Promise<void>) {
      work = promise;
    },
  });
  assert(work instanceof Promise);
  await work;
});

Deno.test("patient scheduler uses only its own secret and fixed function path", async () => {
  const ref = "abcdefghijklmnopqrst", secret = "T".repeat(43);
  const settings = {
    PATIENT_REPLY_SCHEDULER_ENABLED: "true",
    STAFF_PUSH_SUPABASE_PROJECT_REF: ref,
    STAFF_PUSH_SCHEDULER_SECRET: "S".repeat(43),
  };
  assert(await runPatientScheduled(settings) === "not_configured");
  const status = await runPatientScheduled({
    ...settings,
    PATIENT_REPLY_SCHEDULER_SECRET: secret,
  }, (url, options) => {
    assert(
      String(url) ===
        `https://${ref}.supabase.co/functions/v1/patient-reply-worker`,
    );
    assert(
      new Headers(options?.headers).get("authorization") === `Bearer ${secret}`,
    );
    assert(options?.method === "POST" && options?.body == null);
    return Promise.resolve(new Response(null, { status: 200 }));
  });
  assert(status === "invoked");
});
