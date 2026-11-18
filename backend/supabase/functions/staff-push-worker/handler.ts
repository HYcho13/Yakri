import { timingSafeEqual } from "node:crypto";

export type WorkerSummary = {
  status: "processed" | "throttled" | "not_configured";
  jobs: number;
  retried: number;
};
type Deps = {
  schedulerSecret: string | undefined;
  run(): Promise<WorkerSummary>;
};
const encoder = new TextEncoder();
const headers = {
  "content-type": "application/json",
  "cache-control": "no-store",
  "x-content-type-options": "nosniff",
};
const reply = (status: number, value: unknown) =>
  new Response(JSON.stringify(value), { status, headers });
async function matchesSecret(
  expected: string,
  provided: string,
): Promise<boolean> {
  const [a, b] = await Promise.all([
    crypto.subtle.digest("SHA-256", encoder.encode(expected)),
    crypto.subtle.digest("SHA-256", encoder.encode(provided)),
  ]);
  return timingSafeEqual(new Uint8Array(a), new Uint8Array(b));
}

async function hasEmptyBody(req: Request): Promise<boolean> {
  const length = req.headers.get("content-length");
  if (length !== null && (!/^\d+$/.test(length) || Number(length) !== 0)) {
    return false;
  }
  if (!req.body) return true;
  const reader = req.body.getReader();
  let timer: ReturnType<typeof setTimeout> | undefined;
  const timeout = new Promise<null>((resolve) => {
    timer = setTimeout(() => resolve(null), 1500);
  });
  try {
    for (let n = 0; n < 5; n++) {
      const chunk = await Promise.race([reader.read(), timeout]);
      if (!chunk) return false;
      if (chunk.value?.length) return false;
      if (chunk.done) return true;
    }
    return false;
  } finally {
    clearTimeout(timer);
    void reader.cancel().catch(() => {});
  }
}

/** Fixed-operation server scheduler only; client-supplied job IDs are rejected. */
export async function handleStaffPushScheduler(
  req: Request,
  deps: Deps,
): Promise<Response> {
  if (req.method !== "POST") return reply(405, { error: "method_not_allowed" });
  const expected = deps.schedulerSecret ?? "";
  if (!/^[A-Za-z0-9_-]{43,128}$/.test(expected)) {
    return reply(503, { error: "not_configured" });
  }
  const auth = req.headers.get("authorization") ?? "";
  if (auth.length > 160) return reply(401, { error: "unauthorized" });
  const provided = /^Bearer ([A-Za-z0-9_-]{43,128})$/.exec(auth)?.[1] ?? "";
  if (!await matchesSecret(expected, provided)) {
    return reply(401, { error: "unauthorized" });
  }
  if (!await hasEmptyBody(req)) {
    // Scheduler sends no body; no user-controlled target, token, recipient or job.
    return reply(400, { error: "body_not_allowed" });
  }
  try {
    const result = await deps.run();
    if (result.status === "not_configured") {
      return reply(503, { error: "not_configured" });
    }
    return reply(200, {
      status: result.status,
      jobs: result.jobs,
      retried: result.retried,
    });
  } catch {
    // Never return or log provider errors, credentials, recipient data or RPC body.
    return reply(503, { error: "worker_unavailable" });
  }
}
