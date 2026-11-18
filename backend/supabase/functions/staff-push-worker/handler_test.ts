import { handleStaffPushScheduler } from "./handler.ts";
function assert(value: unknown, message = "assertion failed"): asserts value {
  if (!value) throw new Error(message);
}
const secret = "S".repeat(43);
function request(token?: string, body?: string) {
  return new Request("https://example.invalid/functions/v1/staff-push-worker", {
    method: "POST",
    headers: token ? { authorization: `Bearer ${token}` } : {},
    ...(body === undefined ? {} : { body }),
  });
}
Deno.test("missing configuration and non-POST fail closed", async () => {
  let calls = 0;
  const run = () => {
    calls++;
    return Promise.resolve({
      status: "processed" as const,
      jobs: 1,
      retried: 0,
    });
  };
  assert(
    (await handleStaffPushScheduler(request(secret), {
      schedulerSecret: undefined,
      run,
    })).status === 503,
  );
  assert(
    (await handleStaffPushScheduler(new Request("https://example.invalid"), {
      schedulerSecret: secret,
      run,
    })).status === 405,
  );
  assert(calls === 0);
});
Deno.test("unauthorized callers and attacker-controlled bodies cannot run worker", async () => {
  let calls = 0;
  const run = () => {
    calls++;
    return Promise.resolve({
      status: "processed" as const,
      jobs: 1,
      retried: 0,
    });
  };
  for (
    const token of [undefined, "x".repeat(43), secret + "x", "x".repeat(500)]
  ) {
    assert(
      (await handleStaffPushScheduler(request(token), {
        schedulerSecret: secret,
        run,
      })).status === 401,
    );
  }
  assert(
    (await handleStaffPushScheduler(request(secret, '{"job_id":"synthetic"}'), {
      schedulerSecret: secret,
      run,
    })).status === 400,
  );
  assert(calls === 0);
});
Deno.test("valid scheduler receives aggregate status only", async () => {
  const response = await handleStaffPushScheduler(request(secret), {
    schedulerSecret: secret,
    run: () => Promise.resolve({ status: "processed", jobs: 2, retried: 1 }),
  });
  const body = await response.json();
  assert(response.status === 200 && body.jobs === 2 && body.retried === 1);
  assert(
    JSON.stringify(body) === '{"status":"processed","jobs":2,"retried":1}',
  );
  assert(!response.headers.has("access-control-allow-origin"));
});
Deno.test("disabled worker and worker errors never expose exception data", async () => {
  const disabled = await handleStaffPushScheduler(request(secret), {
    schedulerSecret: secret,
    run: () =>
      Promise.resolve({ status: "not_configured", jobs: 0, retried: 0 }),
  });
  assert(disabled.status === 503);
  const error = await handleStaffPushScheduler(request(secret), {
    schedulerSecret: secret,
    run: () => Promise.reject(Error("SYNTHETIC_SECRET")),
  });
  assert(
    error.status === 503 && !(await error.text()).includes("SYNTHETIC_SECRET"),
  );
});
Deno.test("real HTTP POST without a body reaches the authenticated worker", async () => {
  let calls = 0;
  const server = Deno.serve(
    { hostname: "127.0.0.1", port: 0, onListen: () => {} },
    (req) =>
      handleStaffPushScheduler(req, {
        schedulerSecret: secret,
        run: () => {
          calls++;
          return Promise.resolve({ status: "processed", jobs: 0, retried: 0 });
        },
      }),
  );
  try {
    const address = server.addr as Deno.NetAddr;
    const response = await fetch(`http://127.0.0.1:${address.port}`, {
      method: "POST",
      headers: { authorization: `Bearer ${secret}` },
    });
    assert(response.status === 200 && calls === 1);
    await response.body?.cancel();
  } finally {
    await server.shutdown();
  }
});
Deno.test("valid scheduler with unconfigured Firebase never performs DB/network work", async () => {
  const { runConfiguredPrivateWorker } = await import(
    "../../../notifications/private_worker.ts"
  );
  let networkCalls = 0;
  const response = await handleStaffPushScheduler(request(secret), {
    schedulerSecret: secret,
    run: () =>
      runConfiguredPrivateWorker(() => undefined, () => {
        networkCalls++;
        throw Error("unexpected network");
      }),
  });
  assert(response.status === 503 && networkCalls === 0);
});
