// Local-only actual PostgREST adapter QA. Reads an ephemeral 0600 config file.
// FCM is always a synthetic in-memory provider; no network call to Firebase.
import { runStaffPushBatch, type WorkerRpc } from "./db_worker.ts";
const path = Deno.args[0];
if (!path || !path.startsWith("/private/tmp/")) {
  throw Error("private temporary config required");
}
const config = JSON.parse(await Deno.readTextFile(path)) as {
  url: string;
  key: string;
};
const url = new URL(config.url);
if (
  !["127.0.0.1", "localhost"].includes(url.hostname) || url.protocol !== "http:"
) throw Error("local-only");
const client: WorkerRpc = {
  async rpc(name, args = {}) {
    if (!/^staff_push_worker_[a-z_]+$/.test(name)) {
      throw Error("invalid operation");
    }
    const response = await fetch(`${url.origin}/rest/v1/rpc/${name}`, {
      method: "POST",
      headers: {
        apikey: config.key,
        authorization: `Bearer ${config.key}`,
        "content-type": "application/json",
      },
      body: JSON.stringify(args),
    });
    const raw = await response.text();
    return {
      data: response.ok && raw ? JSON.parse(raw) : null,
      error: !response.ok,
    };
  },
};
let sends = 0;
const result = await runStaffPushBatch(client, {
  ready: () => true,
  send: (target, payload) => {
    if (
      target.token !== "synthetic-local-fcm-token" ||
      target.provider !== "fcm" ||
      payload.title !== "새 문의가 있어요" ||
      payload.body !== "약국 업무 화면에서 확인해 주세요." ||
      payload.collapseKey !== "yakri-staff-inquiries"
    ) throw Error("unexpected target or payload");
    sends++;
    return Promise.resolve("sent");
  },
}, 1);
if (
  result.status !== "processed" || result.jobs !== 1 || result.retried !== 0 ||
  sends !== 1
) throw Error("worker integration failed");
const replay = await runStaffPushBatch(client, {
  ready: () => true,
  send: () => Promise.reject(Error("unexpected second send")),
}, 1);
if (replay.status !== "throttled" || sends !== 1) {
  throw Error("tick gate failed");
}
console.log(
  JSON.stringify({
    scope: "local PostgREST RPC with synthetic in-memory provider",
    jobs: result.jobs,
    sends,
    tickThrottled: true,
  }),
);
