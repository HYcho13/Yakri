// deno-lint-ignore-file require-await
import { createFcmProvider } from "./fcm_provider.ts";
const assert = (condition: unknown) => {
  if (!condition) throw Error("assertion_failed");
};
const keypair = await crypto.subtle.generateKey(
  {
    name: "RSASSA-PKCS1-v1_5",
    modulusLength: 2048,
    publicExponent: new Uint8Array([1, 0, 1]),
    hash: "SHA-256",
  },
  true,
  ["sign", "verify"],
);
const key = new Uint8Array(
  await crypto.subtle.exportKey("pkcs8", keypair.privateKey),
);
const config = {
  projectId: "yakri-test",
  clientEmail: "service@yakri-test.iam.gserviceaccount.com",
  privateKeyPem: `-----BEGIN PRIVATE KEY-----\n${
    btoa(String.fromCharCode(...key))
  }\n-----END PRIVATE KEY-----`,
};
const target = {
  id: "40000000-0000-4000-8000-000000000004",
  ownerId: "50000000-0000-4000-8000-000000000005",
  token: "private-device-token",
  provider: "fcm" as const,
};
const payload = {
  title: "새 문의가 있어요",
  body: "약국 업무 화면에서 확인해 주세요.",
  collapseKey: "yakri-staff-inquiries",
};
Deno.test("real OAuth JWT and FCM request use fixed HTTPS endpoints, generic content and token cache", async () => {
  const calls: Array<{ url: string; init: RequestInit }> = [];
  const f: typeof fetch = async (input, init) => {
    const url = String(input);
    calls.push({ url, init: init! });
    return url.includes("oauth2.googleapis.com")
      ? Response.json({ access_token: "private-access", expires_in: 3600 })
      : Response.json({ name: "projects/yakri-test/messages/1" });
  };
  const send = createFcmProvider(config, f);
  assert(await send(target, payload) === "sent");
  assert(await send(target, payload) === "sent");
  assert(
    calls.length === 3 &&
      calls[0].url === "https://oauth2.googleapis.com/token",
  );
  assert(
    calls[1].url ===
      "https://fcm.googleapis.com/v1/projects/yakri-test/messages:send",
  );
  const body = JSON.parse(String(calls[1].init.body));
  assert(
    body.message.fid === target.token &&
      body.message.notification.title === payload.title &&
      body.message.apns.payload.aps.sound === "default" &&
      body.message.android.notification.sound === "default",
  );
  assert(
    !JSON.stringify(body).includes("medicine") &&
      !JSON.stringify(body).includes("patient"),
  );
  const assertion = new URLSearchParams(calls[0].init.body as URLSearchParams)
    .get("assertion")!;
  const parts = assertion.split(".");
  const bytes = Uint8Array.from(
    atob(parts[2].replaceAll("-", "+").replaceAll("_", "/")),
    (c) => c.charCodeAt(0),
  );
  assert(
    await crypto.subtle.verify(
      "RSASSA-PKCS1-v1_5",
      keypair.publicKey,
      bytes,
      new TextEncoder().encode(`${parts[0]}.${parts[1]}`),
    ),
  );
});
Deno.test("unregistered device is invalidated but transient failures retry", async () => {
  let code = "UNREGISTERED";
  const f: typeof fetch = async (input) =>
    String(input).includes("oauth2.googleapis.com")
      ? Response.json({ access_token: "x", expires_in: 3600 })
      : Response.json({ error: { details: [{ errorCode: code }] } }, {
        status: 404,
      });
  const send = createFcmProvider(config, f);
  assert(await send(target, payload) === "invalid_token");
  code = "UNAVAILABLE";
  assert(await send(target, payload) === "retry");
});
Deno.test("rejects untrusted configuration, payload and unsupported provider", async () => {
  let failed = false;
  try {
    createFcmProvider({ ...config, projectId: "../bad" });
  } catch {
    failed = true;
  }
  assert(failed);
  const send = createFcmProvider(config, async () => {
    throw Error("network must not be called");
  });
  assert(await send({ ...target, provider: "apns" }, payload) === "retry");
  assert(await send(target, { ...payload, body: "private" }) === "retry");
});

Deno.test("real dispatch core reaches real FCM adapter with generic collapse key", async () => {
  const { dispatchQueuedInquiry } = await import("./dispatch.ts");
  const job = "10000000-0000-4000-8000-000000000001";
  const pharmacy = "20000000-0000-4000-8000-000000000002";
  const inquiry = "30000000-0000-4000-8000-000000000003";
  const requests: string[] = [];
  const fetcher: typeof fetch = async (input, init) => {
    if (String(input).includes("oauth2.googleapis.com")) {
      return Response.json({
        access_token: "private-access",
        expires_in: 3600,
      });
    }
    requests.push(String(init?.body));
    return Response.json({ name: "projects/yakri-test/messages/1" });
  };
  const result = await dispatchQueuedInquiry(job, {
    ready: () => true,
    loadJob: async () => ({
      id: job,
      pharmacyId: pharmacy,
      inquiryId: inquiry,
    }),
    isPending: async () => true,
    listTargets: async () => [target],
    isEligible: async () => true,
    claimDelivery: async () => "lease",
    send: createFcmProvider(config, fetcher),
    completeDelivery: async (_lease, status) => {
      assert(status === "sent");
    },
    invalidateToken: async () => {
      throw Error("unexpected");
    },
  });
  assert(result.sent === 1 && requests.length === 1);
  const body = JSON.parse(requests[0]);
  assert(body.message.fid === target.token);
  assert(body.message.android.collapse_key === "yakri-staff-inquiries");
  assert(!requests[0].includes(inquiry) && !requests[0].includes(job));
});
