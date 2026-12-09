/** Private scheduled invocation only: no public operation to submit jobs. */
export async function runScheduled(env, fetcher = fetch) {
  if (env.STAFF_PUSH_SCHEDULER_ENABLED !== "true") return "disabled";
  return invoke(
    env.STAFF_PUSH_SUPABASE_PROJECT_REF,
    env.STAFF_PUSH_SCHEDULER_SECRET,
    "staff-push-worker",
    fetcher,
  );
}

export async function runPatientScheduled(env, fetcher = fetch) {
  if (env.PATIENT_REPLY_SCHEDULER_ENABLED !== "true") return "disabled";
  return invoke(
    env.STAFF_PUSH_SUPABASE_PROJECT_REF,
    env.PATIENT_REPLY_SCHEDULER_SECRET,
    "patient-reply-worker",
    fetcher,
  );
}

async function invoke(ref = "", secret = "", functionName, fetcher) {
  if (!/^[a-z0-9]{20}$/.test(ref) || !/^[A-Za-z0-9_-]{43,128}$/.test(secret)) {
    return "not_configured";
  }
  try {
    const response = await fetcher(
      `https://${ref}.supabase.co/functions/v1/${functionName}`,
      {
        method: "POST",
        redirect: "error",
        signal: AbortSignal.timeout(120000),
        headers: { authorization: `Bearer ${secret}` },
      },
    );
    await response.body?.cancel();
    return response.ok ? "invoked" : "unavailable";
  } catch {
    return "unavailable";
  }
}
export default {
  scheduled(_event, env, ctx) {
    ctx.waitUntil(
      runPatientScheduled(env).then((status) => {
        if (status === "unavailable") {
          console.warn("patient_reply_scheduler_unavailable");
        }
      }),
    );
    ctx.waitUntil(
      runScheduled(env).then((status) => {
        if (status === "unavailable") {
          console.warn("staff_push_scheduler_unavailable");
        }
      }),
    );
  },
  fetch() {
    return new Response("Not found", {
      status: 404,
      headers: { "cache-control": "no-store" },
    });
  },
};
