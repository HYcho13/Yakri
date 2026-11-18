/**
 * Provider-independent dispatch core for a future private server worker.
 * No HTTP endpoint, token storage, scheduler or provider is configured here.
 */
export type NotificationJob = {
  id: string;
  pharmacyId: string;
  inquiryId: string;
};
export type NotificationTarget = {
  id: string;
  ownerId: string;
  token: string;
  provider: "apns" | "fcm";
};
export type ProviderResult = "sent" | "invalid_token" | "retry";
export type NotificationDependencies = {
  ready(): boolean;
  loadJob(jobId: string): Promise<NotificationJob | null>;
  isPending(job: NotificationJob): Promise<boolean>;
  listTargets(pharmacyId: string): Promise<NotificationTarget[]>;
  isEligible(
    ownerId: string,
    pharmacyId: string,
    targetId: string,
  ): Promise<boolean>;
  /** Atomic per-(job, device) lease: null means already delivered or claimed. */
  claimDelivery(jobId: string, targetId: string): Promise<string | null>;
  send(
    target: NotificationTarget,
    payload: { title: string; body: string; collapseKey: string },
  ): Promise<ProviderResult>;
  completeDelivery(
    lease: string,
    result: ProviderResult | "skipped",
  ): Promise<void>;
  invalidateToken(targetId: string): Promise<void>;
};
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** The caller must be a private trusted worker; a user cannot supply targets. */
export async function dispatchQueuedInquiry(
  jobId: string,
  d: NotificationDependencies,
) {
  if (!uuid.test(jobId)) throw new Error("invalid_job_id");
  if (!d.ready()) {
    return { status: "not_configured", sent: 0, skipped: 0, retry: 0 } as const;
  }
  const job = await d.loadJob(jobId);
  if (
    !job || job.id !== jobId || !uuid.test(job.pharmacyId) ||
    !uuid.test(job.inquiryId)
  ) {
    return { status: "unavailable", sent: 0, skipped: 0, retry: 0 } as const;
  }
  if (!await d.isPending(job)) {
    return {
      status: "no_longer_pending",
      sent: 0,
      skipped: 0,
      retry: 0,
    } as const;
  }
  const targets = await d.listTargets(job.pharmacyId);
  if (!Array.isArray(targets) || targets.length > 100) {
    throw new Error("invalid_target_set");
  }
  let sent = 0, skipped = 0, retry = 0;
  const seen = new Set<string>();
  for (const target of targets) {
    if (
      !uuid.test(target.id) || !uuid.test(target.ownerId) ||
      seen.has(target.id) ||
      !["apns", "fcm"].includes(target.provider) ||
      typeof target.token !== "string" ||
      target.token.length < 1 || target.token.length > 4096 ||
      Array.from(target.token).some((c) =>
        c.charCodeAt(0) <= 32 || c.charCodeAt(0) === 127
      )
    ) {
      skipped++;
      continue;
    }
    seen.add(target.id);
    if (!await d.isEligible(target.ownerId, job.pharmacyId, target.id)) {
      skipped++;
      continue;
    }
    const lease = await d.claimDelivery(job.id, target.id);
    if (!lease) {
      skipped++;
      continue;
    }
    if (
      !await d.isPending(job) ||
      !await d.isEligible(target.ownerId, job.pharmacyId, target.id)
    ) {
      await d.completeDelivery(lease, "skipped");
      skipped++;
      continue;
    }
    let result: ProviderResult;
    try {
      result = await d.send(target, {
        title: "새 문의가 있어요",
        body: "약국 업무 화면에서 확인해 주세요.",
        collapseKey: "yakri-staff-inquiries",
      });
      if (!["sent", "invalid_token", "retry"].includes(result)) {
        result = "retry";
      }
    } catch {
      result = "retry";
    }
    if (result === "invalid_token") await d.invalidateToken(target.id);
    await d.completeDelivery(lease, result);
    if (result === "sent") sent++;
    else if (result === "retry") retry++;
    else skipped++;
  }
  return { status: "processed", sent, skipped, retry } as const;
}
