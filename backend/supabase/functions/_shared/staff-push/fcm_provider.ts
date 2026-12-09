import {
  type PatientReply,
  patientReplyMessage,
} from "./patient_reply_message.ts";
import type { NotificationTarget, ProviderResult } from "./dispatch.ts";

export type FcmConfiguration = {
  projectId: string;
  clientEmail: string;
  /** PKCS#8 service-account key. Server secret only: never send to app or logs. */
  privateKeyPem: string;
};
type Fetch = typeof fetch;
const tokenUrl = "https://oauth2.googleapis.com/token";
const scope = "https://www.googleapis.com/auth/firebase.messaging";
const encoder = new TextEncoder();
const b64url = (bytes: Uint8Array) =>
  btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll("/", "_")
    .replace(/=+$/, "");
function encodeJson(value: unknown) {
  return b64url(encoder.encode(JSON.stringify(value)));
}

async function boundedText(
  response: Response,
  maxBytes = 16384,
): Promise<string> {
  if (
    Number(response.headers.get("content-length") ?? "0") > maxBytes ||
    !response.body
  ) {
    throw new Error("provider_response_invalid");
  }
  const reader = response.body.getReader();
  const chunks: Uint8Array[] = [];
  let size = 0;
  try {
    while (true) {
      const chunk = await reader.read();
      if (chunk.done) break;
      size += chunk.value.byteLength;
      if (size > maxBytes) throw new Error("provider_response_invalid");
      chunks.push(chunk.value);
    }
  } finally {
    await reader.cancel();
    reader.releaseLock();
  }
  const bytes = new Uint8Array(size);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.length;
  }
  return new TextDecoder("utf-8", { fatal: true }).decode(bytes);
}

/** Fixed Google HTTPS endpoints only. No user-controlled URL or logging of credentials. */
export function createFcmProvider(
  config: FcmConfiguration,
  fetcher: Fetch = fetch,
) {
  if (
    !/^[a-z][a-z0-9-]{4,28}[a-z0-9]$/.test(config.projectId) ||
    !/^[A-Za-z0-9._-]+@[A-Za-z0-9.-]+\.iam\.gserviceaccount\.com$/.test(
      config.clientEmail,
    ) ||
    !config.privateKeyPem.includes("-----BEGIN PRIVATE KEY-----")
  ) {
    throw new Error("fcm_not_configured");
  }
  let cached: { token: string; expires: number } | undefined;
  let loading: Promise<string> | undefined;
  async function accessToken(): Promise<string> {
    const now = Math.floor(Date.now() / 1000);
    if (cached && cached.expires > now + 60) return cached.token;
    if (loading) return loading;
    loading = (async () => {
      const pem = config.privateKeyPem.replace(
        "-----BEGIN PRIVATE KEY-----",
        "",
      )
        .replace("-----END PRIVATE KEY-----", "").replace(/\s/g, "");
      const raw = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
      const key = await crypto.subtle.importKey(
        "pkcs8",
        raw,
        { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
        false,
        ["sign"],
      );
      const header = encodeJson({ alg: "RS256", typ: "JWT" });
      const claims = encodeJson({
        iss: config.clientEmail,
        scope,
        aud: tokenUrl,
        iat: now,
        exp: now + 3600,
      });
      const unsigned = `${header}.${claims}`;
      const signature = await crypto.subtle.sign(
        "RSASSA-PKCS1-v1_5",
        key,
        encoder.encode(unsigned),
      );
      const assertion = `${unsigned}.${b64url(new Uint8Array(signature))}`;
      const result = await fetcher(tokenUrl, {
        method: "POST",
        redirect: "error",
        signal: AbortSignal.timeout(6000),
        headers: { "content-type": "application/x-www-form-urlencoded" },
        body: new URLSearchParams({
          grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
          assertion,
        }),
      });
      if (
        !result.ok ||
        Number(result.headers.get("content-length") ?? "0") > 16384
      ) throw new Error("fcm_auth_failed");
      const text = await boundedText(result);
      const body = JSON.parse(text);
      if (
        typeof body.access_token !== "string" ||
        body.access_token.length > 8192 ||
        Array.from(body.access_token as string).some((c) =>
          c.charCodeAt(0) <= 32 || c.charCodeAt(0) >= 127
        ) ||
        !Number.isFinite(body.expires_in) || body.expires_in < 60
      ) throw new Error("fcm_auth_failed");
      cached = {
        token: body.access_token,
        expires: now + Math.min(Number(body.expires_in), 3600),
      };
      return cached.token;
    })();
    try {
      return await loading;
    } finally {
      loading = undefined;
    }
  }
  async function sendMessage(message: unknown): Promise<ProviderResult> {
    try {
      const token = await accessToken();
      const response = await fetcher(
        `https://fcm.googleapis.com/v1/projects/${config.projectId}/messages:send`,
        {
          method: "POST",
          redirect: "error",
          signal: AbortSignal.timeout(6000),
          headers: {
            authorization: `Bearer ${token}`,
            "content-type": "application/json",
          },
          body: JSON.stringify({ message }),
        },
      );
      if (response.ok) {
        const body = JSON.parse(await boundedText(response));
        return typeof body.name === "string" &&
            body.name.startsWith(`projects/${config.projectId}/messages/`)
          ? "sent"
          : "retry";
      }
      if (Number(response.headers.get("content-length") ?? "0") > 16384) {
        return "retry";
      }
      const text = await boundedText(response);
      let body: { error?: { details?: Array<{ errorCode?: string }> } } = {};
      try {
        body = JSON.parse(text);
      } catch {
        return "retry";
      }
      if (
        body.error?.details?.some((detail) =>
          detail.errorCode === "UNREGISTERED"
        )
      ) return "invalid_token";
      return "retry";
    } catch {
      return "retry";
    }
  }

  const send = async (
    target: NotificationTarget,
    payload: { title: string; body: string; collapseKey: string },
  ): Promise<ProviderResult> => {
    if (
      target.provider !== "fcm" || !target.token ||
      target.token.length > 4096 ||
      payload.title !== "새 문의가 있어요" ||
      payload.body !== "약국 업무 화면에서 확인해 주세요." ||
      payload.collapseKey !== "yakri-staff-inquiries"
    ) return "retry";
    return sendMessage({
      fid: target.token,
      notification: { title: payload.title, body: payload.body },
      android: {
        collapse_key: payload.collapseKey,
        notification: { tag: payload.collapseKey, sound: "default" },
      },
      apns: {
        headers: { "apns-collapse-id": payload.collapseKey },
        payload: { aps: { sound: "default" } },
      },
    });
  };

  return Object.assign(send, {
    async sendPatientReply(reply: PatientReply): Promise<ProviderResult> {
      const message = patientReplyMessage(reply);
      return message === null ? "invalid_token" : await sendMessage(message);
    },
  });
}
