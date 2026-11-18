import {
  runStaffPushBatch,
  type StaffPushProvider,
  type WorkerRpc,
} from "./db_worker.ts";
const id = "11111111-1111-4111-8111-111111111111";
const ph = "22222222-2222-4222-8222-222222222222";
const inquiry = "33333333-3333-4333-8333-333333333333";
const target = "44444444-4444-4444-8444-444444444444";
const owner = "55555555-5555-4555-8555-555555555555";
const jobLease = "66666666-6666-4666-8666-666666666666";
const deliveryLease = "77777777-7777-4777-8777-777777777777";
function assert(value: unknown, message = "assertion failed"): asserts value {
  if (!value) throw new Error(message);
}
function fixture(
  { pending = true, eligible = true, token = "SYNTHETIC_TOKEN_123" } = {},
) {
  let claims = 0;
  const calls: { name: string; args: Record<string, unknown> }[] = [];
  const client: WorkerRpc = {
    rpc(name, args = {}) {
      calls.push({ name, args });
      let data: unknown = null;
      switch (name) {
        case "staff_push_worker_enabled":
          data = true;
          break;
        case "staff_push_worker_begin_tick":
          data = true;
          break;
        case "staff_push_worker_cleanup":
          data = 0;
          break;
        case "staff_push_worker_claim_jobs":
          data = claims++ === 0 ? [{ job_id: id, job_lease: jobLease }] : [];
          break;
        case "staff_push_worker_load_job":
          data = { id, pharmacyId: ph, inquiryId: inquiry };
          break;
        case "staff_push_worker_pending":
          data = pending;
          break;
        case "staff_push_worker_targets":
          data = [{ id: target, ownerId: owner, provider: "fcm", token }];
          break;
        case "staff_push_worker_renew_job":
          data = true;
          break;
        case "staff_push_worker_eligible":
          data = eligible;
          break;
        case "staff_push_worker_claim_delivery":
          data = deliveryLease;
          break;
        case "staff_push_worker_finish_delivery":
        case "staff_push_worker_finish_job":
          break;
        default:
          throw new Error("unexpected RPC");
      }
      return Promise.resolve({ data, error: null });
    },
  };
  return { client, calls };
}
Deno.test("provider off makes no database calls", async () => {
  const { client, calls } = fixture();
  const provider: StaffPushProvider = {
    ready: () => false,
    send: () => Promise.resolve("sent"),
  };
  assert(
    (await runStaffPushBatch(client, provider)).status === "not_configured",
  );
  assert(calls.length === 0);
});
Deno.test("successful send uses generic payload and records lease-bound result", async () => {
  const { client, calls } = fixture();
  let message: unknown;
  const provider: StaffPushProvider = {
    ready: () => true,
    send: (_target, payload) => {
      message = payload;
      return Promise.resolve("sent");
    },
  };
  const result = await runStaffPushBatch(client, provider);
  assert(result.jobs === 1 && result.retried === 0);
  assert(
    JSON.stringify(message) ==
      JSON.stringify({
        title: "새 문의가 있어요",
        body: "약국 업무 화면에서 확인해 주세요.",
        collapseKey: "yakri-staff-inquiries",
      }),
  );
  assert(calls.some((c) => c.name === "staff_push_worker_renew_job"));
  const finish = calls.find((c) =>
    c.name === "staff_push_worker_finish_delivery"
  );
  assert(
    finish?.args.delivery_lease === deliveryLease &&
      finish.args.outcome === "sent",
  );
  assert(
    calls.find((c) => c.name === "staff_push_worker_finish_job")?.args.retry ===
      false,
  );
});
Deno.test("provider error is retried without exposing payload or marking success", async () => {
  const { client, calls } = fixture();
  const provider: StaffPushProvider = {
    ready: () => true,
    send: () => Promise.reject(new Error("synthetic-provider-fault")),
  };
  const result = await runStaffPushBatch(client, provider);
  assert(result.jobs === 1 && result.retried === 1);
  assert(
    calls.find((c) => c.name === "staff_push_worker_finish_delivery")?.args
      .outcome === "retry",
  );
  assert(
    calls.find((c) => c.name === "staff_push_worker_finish_job")?.args.retry ===
      true,
  );
  assert(!JSON.stringify(calls).includes("SYNTHETIC_TOKEN_123"));
});
Deno.test("revoked recipients and already received requests are not sent", async () => {
  for (const opts of [{ eligible: false }, { pending: false }]) {
    const { client, calls } = fixture(opts);
    let sends = 0;
    const provider: StaffPushProvider = {
      ready: () => true,
      send: () => {
        sends++;
        return Promise.resolve("sent");
      },
    };
    await runStaffPushBatch(client, provider);
    assert(sends === 0);
    assert(!calls.some((c) => c.name === "staff_push_worker_claim_delivery"));
  }
});
Deno.test("invalid token is invalidated only by lease-bound completion", async () => {
  const { client, calls } = fixture();
  const provider: StaffPushProvider = {
    ready: () => true,
    send: () => Promise.resolve("invalid_token"),
  };
  await runStaffPushBatch(client, provider);
  const finish = calls.find((c) =>
    c.name === "staff_push_worker_finish_delivery"
  );
  assert(
    finish?.args.outcome === "invalid_token" &&
      finish.args.delivery_lease === deliveryLease,
  );
  assert(
    !calls.some((c) =>
      c.name.includes("delete") || c.name.includes("invalidate")
    ),
  );
});
Deno.test("global scheduler throttle never claims work or sends", async () => {
  const calls: string[] = [];
  const client: WorkerRpc = {
    rpc(name) {
      calls.push(name);
      return Promise.resolve({
        data: name === "staff_push_worker_enabled",
        error: null,
      });
    },
  };
  const provider: StaffPushProvider = {
    ready: () => true,
    send: () => {
      throw Error("unexpected");
    },
  };
  const result = await runStaffPushBatch(client, provider);
  assert(result.status === "throttled" && result.jobs === 0);
  assert(
    calls.length === 2 && calls[0] === "staff_push_worker_enabled" &&
      calls[1] === "staff_push_worker_begin_tick",
  );
});
Deno.test("database feature flag off reports not configured without claiming", async () => {
  const calls: string[] = [];
  const client: WorkerRpc = {
    rpc(name) {
      calls.push(name);
      return Promise.resolve({ data: false, error: null });
    },
  };
  const provider: StaffPushProvider = {
    ready: () => true,
    send: () => {
      throw Error("unexpected");
    },
  };
  const result = await runStaffPushBatch(client, provider);
  assert(
    result.status === "not_configured" && calls.length === 1 &&
      calls[0] === "staff_push_worker_enabled",
  );
});
