import { buildPrivateRpc } from "../_shared/staff-push/private_worker.ts";
import { createFcmProvider } from "../_shared/staff-push/fcm_provider.ts";
import type { PatientReply } from "../_shared/staff-push/patient_reply_message.ts";
import { handleStaffPushScheduler } from "../staff-push-worker/handler.ts";

type Job = PatientReply & { id: string; lease: string };
const env = (name: string) => Deno.env.get(name) ?? "";

Deno.serve((req) =>
  handleStaffPushScheduler(req, {
    schedulerSecret: env("PATIENT_REPLY_SCHEDULER_SECRET"),
    async run() {
      if (env("PATIENT_REPLY_WORKER_ENABLED") !== "true") {
        return { status: "not_configured", jobs: 0, retried: 0 };
      }
      const rpc = buildPrivateRpc(
        env("SUPABASE_URL"),
        env("STAFF_PUSH_SUPABASE_PROJECT_REF"),
        env("SUPABASE_SECRET_KEY") || env("SUPABASE_SERVICE_ROLE_KEY"),
      );
      const provider = createFcmProvider({
        projectId: env("FCM_PROJECT_ID"),
        clientEmail: env("FCM_CLIENT_EMAIL"),
        privateKeyPem: env("FCM_PRIVATE_KEY"),
      });
      const claimed = await rpc.rpc("patient_reply_worker_claim");
      if (claimed.error || !Array.isArray(claimed.data)) {
        throw new Error("patient_claim_failed");
      }
      const outcomes = await Promise.all(
        (claimed.data as Job[]).map(async (job) => {
          const identity = { target_id: job.id, target_lease: job.lease };
          const valid = await rpc.rpc(
            "patient_reply_worker_eligible",
            identity,
          );
          if (valid.error) return true;
          const retry = valid.data === true &&
            await provider.sendPatientReply(job) === "retry";
          const result = await rpc.rpc("patient_reply_worker_finish", {
            ...identity,
            retry,
          });
          return retry || Boolean(result.error);
        }),
      );
      return {
        status: "processed",
        jobs: outcomes.length,
        retried: outcomes.filter(Boolean).length,
      };
    },
  })
);
