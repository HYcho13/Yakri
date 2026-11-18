export * from "../supabase/functions/_shared/staff-push/private_worker.ts";
import { runConfiguredPrivateWorker } from "../supabase/functions/_shared/staff-push/private_worker.ts";

if (import.meta.main) {
  try {
    const result = await runConfiguredPrivateWorker((name) =>
      Deno.env.get(name)
    );
    console.log(JSON.stringify(result));
  } catch {
    console.error("staff_push_worker_unavailable");
    Deno.exit(1);
  }
}
