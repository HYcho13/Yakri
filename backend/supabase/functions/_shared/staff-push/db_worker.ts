import {
  dispatchQueuedInquiry,
  type NotificationDependencies,
  type NotificationJob,
  type NotificationTarget,
} from "./dispatch.ts";

/** Server-only adapter. Inject a service_role RPC client only in trusted worker code.
 * Do not expose service credentials or this worker entry to a user-facing endpoint.
 */
type RpcResult = { data: unknown; error: unknown };
export type WorkerRpc = {
  rpc(name: string, args?: Record<string, unknown>): PromiseLike<RpcResult>;
};
export type StaffPushProvider = Pick<
  NotificationDependencies,
  "ready" | "send"
>;
type Lease = { job_id: string; job_lease: string };

export async function runStaffPushBatch(
  client: WorkerRpc,
  provider: StaffPushProvider,
  limit = 10,
) {
  if (!provider.ready()) {
    return { status: "not_configured", jobs: 0, retried: 0 } as const;
  }
  if (!Number.isInteger(limit) || limit < 1 || limit > 50) {
    throw new Error("invalid_batch_limit");
  }
  const rpc = async (name: string, args: Record<string, unknown> = {}) => {
    const { data, error } = await client.rpc(name, args);
    if (error) throw new Error("push_database_unavailable");
    return data;
  };
  if (await rpc("staff_push_worker_enabled") !== true) {
    return { status: "not_configured", jobs: 0, retried: 0 } as const;
  }
  // Global database gate prevents concurrent authorised scheduler calls from
  // creating unbounded worker traffic; it never carries any user information.
  if (await rpc("staff_push_worker_begin_tick") !== true) {
    return { status: "throttled", jobs: 0, retried: 0 } as const;
  }
  await rpc("staff_push_worker_cleanup");
  let jobs = 0, retried = 0;
  for (let n = 0; n < limit; n++) {
    // Claim one job at a time so unstarted jobs cannot expire in a local batch.
    const rows = await rpc("staff_push_worker_claim_jobs", { max_jobs: 1 });
    if (!Array.isArray(rows) || rows.length > 1) {
      throw new Error("invalid_job_claim");
    }
    if (!rows.length) break;
    const claim = rows[0] as Lease;
    if (
      typeof claim?.job_id !== "string" || typeof claim.job_lease !== "string"
    ) throw new Error("invalid_job_claim");
    const job = claim.job_id, lease = claim.job_lease;
    const common = { job, lease };
    const deps: NotificationDependencies = {
      ready: () => provider.ready(),
      loadJob: async () =>
        await rpc("staff_push_worker_load_job", common) as
          | NotificationJob
          | null,
      isPending: async () =>
        await rpc("staff_push_worker_pending", common) === true,
      listTargets: async () =>
        await rpc("staff_push_worker_targets", common) as NotificationTarget[],
      isEligible: async (owner, _pharmacy, target) => {
        // Renew before each target: sequential provider calls can otherwise outlive a job lease.
        if (await rpc("staff_push_worker_renew_job", common) !== true) {
          return false;
        }
        return await rpc("staff_push_worker_eligible", {
          ...common,
          target,
          owner,
        }) === true;
      },
      claimDelivery: async (_job, target) =>
        await rpc("staff_push_worker_claim_delivery", { ...common, target }) as
          | string
          | null,
      send: provider.send,
      completeDelivery: async (delivery_lease, outcome) => {
        await rpc("staff_push_worker_finish_delivery", {
          ...common,
          delivery_lease,
          outcome,
        });
      },
      // Atomic finish_delivery deletes an invalid token *after* verifying both leases.
      invalidateToken: async () => {},
    };
    let retry = true;
    try {
      const result = await dispatchQueuedInquiry(job, deps);
      retry = result.status === "processed"
        ? result.retry > 0
        : result.status !== "no_longer_pending";
    } catch {
      // Retain generic retry state; never log token, recipient, patient or request payload.
      retry = true;
    }
    try {
      await rpc("staff_push_worker_finish_job", { ...common, retry });
    } catch {
      // An expired lease is reclaimed by another run. Do not mark it delivered here.
      retry = true;
    }
    jobs++;
    if (retry) retried++;
  }
  return { status: "processed", jobs, retried } as const;
}
