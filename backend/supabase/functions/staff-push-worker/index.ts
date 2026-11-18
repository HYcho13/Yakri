import { handleStaffPushScheduler } from "./handler.ts";
import { runConfiguredPrivateWorker } from "../_shared/staff-push/private_worker.ts";

Deno.serve((req) =>
  handleStaffPushScheduler(req, {
    schedulerSecret: Deno.env.get("STAFF_PUSH_SCHEDULER_SECRET"),
    run: () => runConfiguredPrivateWorker((name) => Deno.env.get(name)),
  })
);
