// deno-lint-ignore-file require-await
import {
  dispatchQueuedInquiry,
  type NotificationDependencies,
  type NotificationTarget,
} from "./dispatch.ts";
const job = "10000000-0000-4000-8000-000000000001";
const pharmacy = "20000000-0000-4000-8000-000000000002";
const inquiry = "30000000-0000-4000-8000-000000000003";
const device = "40000000-0000-4000-8000-000000000004";
const owner = "50000000-0000-4000-8000-000000000005";
const target: NotificationTarget = {
  id: device,
  ownerId: owner,
  token: "private-token",
  provider: "apns",
};
function assert(value: unknown, message: string): asserts value {
  if (!value) throw Error(message);
}
function fixture(): NotificationDependencies & {
  sent: unknown[];
  completed: string[];
  invalidated: string[];
} {
  const sent: unknown[] = [],
    completed: string[] = [],
    invalidated: string[] = [];
  return {
    sent,
    completed,
    invalidated,
    ready: () => true,
    loadJob: async () => ({
      id: job,
      pharmacyId: pharmacy,
      inquiryId: inquiry,
    }),
    isPending: async () => true,
    listTargets: async () => [target],
    isEligible: async (u, p, t) =>
      u === owner && p === pharmacy && t === device,
    claimDelivery: async () => "lease",
    send: async (_target, payload) => {
      sent.push(payload);
      return "sent";
    },
    completeDelivery: async (_lease, result) => {
      completed.push(result);
    },
    invalidateToken: async (id) => {
      invalidated.push(id);
    },
  };
}
Deno.test("not configured is closed and never loads targets", async () => {
  const d = fixture();
  d.ready = () => false;
  d.loadJob = async () => {
    throw Error("called");
  };
  assert(
    (await dispatchQueuedInquiry(job, d)).status === "not_configured",
    "must be disabled",
  );
});
Deno.test("delivers only generic notification to eligible scoped device", async () => {
  const d = fixture();
  const result = await dispatchQueuedInquiry(job, d);
  assert(
    result.sent === 1 && d.completed[0] === "sent",
    "expected one delivery",
  );
  const payload = JSON.stringify(d.sent);
  assert(
    !/private-token|medicine|patient|pharmacyId|inquiryId/i.test(payload),
    "sensitive payload",
  );
});
Deno.test("revoked membership immediately before send is skipped", async () => {
  const d = fixture();
  let n = 0;
  d.isEligible = async () => ++n === 1;
  const result = await dispatchQueuedInquiry(job, d);
  assert(
    result.skipped === 1 && d.sent.length === 0 && d.completed[0] === "skipped",
    "revoked sent",
  );
});
Deno.test("no longer pending, duplicate devices and prior claim do not duplicate", async () => {
  const d = fixture();
  d.isPending = async () => false;
  assert(
    (await dispatchQueuedInquiry(job, d)).status === "no_longer_pending",
    "pending check",
  );
  d.isPending = async () => true;
  d.listTargets = async () => [target, target];
  assert(
    (await dispatchQueuedInquiry(job, d)).sent === 1 && d.sent.length === 1,
    "duplicate target",
  );
  d.claimDelivery = async () => null;
  assert(
    (await dispatchQueuedInquiry(job, d)).sent === 0 && d.sent.length === 1,
    "duplicate lease",
  );
});
Deno.test("provider failure retries, invalid token is disabled", async () => {
  const d = fixture();
  d.send = async () => {
    throw Error("provider details must not escape");
  };
  const a = await dispatchQueuedInquiry(job, d);
  assert(a.retry === 1 && d.completed[0] === "retry", "retry missing");
  d.send = async () => "invalid_token";
  const b = await dispatchQueuedInquiry(job, d);
  assert(
    b.skipped === 1 && d.invalidated[0] === device,
    "invalid token not disabled",
  );
});
Deno.test("untrusted IDs and excessive fanout are rejected", async () => {
  const d = fixture();
  let invalid = false;
  try {
    await dispatchQueuedInquiry("invalid", d);
  } catch {
    invalid = true;
  }
  assert(invalid, "bad id accepted");
  d.listTargets = async () => Array.from({ length: 101 }, () => target);
  let over = false;
  try {
    await dispatchQueuedInquiry(job, d);
  } catch {
    over = true;
  }
  assert(over && d.sent.length === 0, "unbounded fanout accepted");
});
