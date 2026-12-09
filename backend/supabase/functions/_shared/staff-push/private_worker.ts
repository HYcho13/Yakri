import { createFcmProvider, type FcmConfiguration } from "./fcm_provider.ts";
import { runStaffPushBatch, type WorkerRpc } from "./db_worker.ts";

const allowedRpc = new Set([
  "staff_push_worker_enabled",
  "staff_push_worker_begin_tick",
  "staff_push_worker_cleanup",
  "staff_push_worker_claim_jobs",
  "staff_push_worker_renew_job",
  "staff_push_worker_load_job",
  "staff_push_worker_pending",
  "staff_push_worker_targets",
  "staff_push_worker_eligible",
  "staff_push_worker_claim_delivery",
  "staff_push_worker_finish_delivery",
  "staff_push_worker_finish_job",
  "patient_reply_worker_claim",
  "patient_reply_worker_finish",
  "patient_reply_worker_eligible",
]);

/** Exact configured project only. Credentials must never be sent to redirects. */
export function buildPrivateRpc(
  baseUrl: string,
  projectRef: string,
  secret: string,
  fetcher: typeof fetch = fetch,
): WorkerRpc {
  if (
    !/^[a-z0-9]{20}$/.test(projectRef) ||
    (!/^sb_secret_[A-Za-z0-9_-]+$/.test(secret) &&
      !/^eyJ[A-Za-z0-9_.-]+$/.test(secret)) ||
    secret.length > 4096
  ) {
    throw new Error("push_worker_not_configured");
  }
  const base = new URL(baseUrl);
  if (
    base.protocol !== "https:" ||
    base.hostname !== `${projectRef}.supabase.co` ||
    base.username || base.password || base.port || base.search || base.hash ||
    !["", "/"].includes(base.pathname)
  ) {
    throw new Error("push_worker_not_configured");
  }
  return {
    async rpc(name, args = {}) {
      if (!allowedRpc.has(name)) throw new Error("invalid_worker_operation");
      const response = await fetcher(`${base.origin}/rest/v1/rpc/${name}`, {
        method: "POST",
        redirect: "error",
        signal: AbortSignal.timeout(6000),
        headers: {
          apikey: secret,
          ...(secret.startsWith("sb_secret_")
            ? {}
            : { authorization: `Bearer ${secret}` }),
          "content-type": "application/json",
        },
        body: JSON.stringify(args),
      });
      if (response.status === 204) return { data: null, error: null };
      if (
        !response.ok ||
        Number(response.headers.get("content-length") ?? "0") > 1048576 ||
        !response.body
      ) {
        return { data: null, error: true };
      }
      const reader = response.body.getReader();
      const chunks: Uint8Array[] = [];
      let length = 0;
      try {
        while (true) {
          const chunk = await reader.read();
          if (chunk.done) break;
          length += chunk.value.length;
          if (length > 1048576) return { data: null, error: true };
          chunks.push(chunk.value);
        }
      } finally {
        await reader.cancel();
        reader.releaseLock();
      }
      const bytes = new Uint8Array(length);
      let offset = 0;
      for (const chunk of chunks) {
        bytes.set(chunk, offset);
        offset += chunk.length;
      }
      const raw = new TextDecoder("utf-8", { fatal: true }).decode(bytes);
      return { data: raw ? JSON.parse(raw) : null, error: null };
    },
  };
}

/** Explicit worker entry for a private scheduler. Disabled if any configuration is missing. */
export async function runConfiguredPrivateWorker(
  env: (name: string) => string | undefined,
  fetcher: typeof fetch = fetch,
) {
  if (env("STAFF_PUSH_WORKER_ENABLED") !== "true") {
    return { status: "not_configured", jobs: 0, retried: 0 } as const;
  }
  const baseUrl = env("SUPABASE_URL") ?? "";
  const projectRef = env("STAFF_PUSH_SUPABASE_PROJECT_REF") ?? "";
  const secret = env("SUPABASE_SECRET_KEY") ??
    env("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const config: FcmConfiguration = {
    projectId: env("FCM_PROJECT_ID") ?? "",
    clientEmail: env("FCM_CLIENT_EMAIL") ?? "",
    privateKeyPem: env("FCM_PRIVATE_KEY") ?? "",
  };
  // Validate all configuration before making any database/network call.
  const client = buildPrivateRpc(baseUrl, projectRef, secret, fetcher);
  const send = createFcmProvider(config, fetcher);
  // The batch claims one job at a time. If a scheduler deadline interrupts
  // an active job, its lease expires and already-sent targets are skipped.
  return await runStaffPushBatch(client, { ready: () => true, send }, 10);
}
