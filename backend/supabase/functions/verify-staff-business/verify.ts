export type BusinessInput = {
  email: string;
  pharmacy_name: string;
  address: string;
  business_number: string;
  representative_name: string;
  opened_on: string;
  accepted_collection_consent: boolean;
};
export interface VerificationStore {
  reserve(actorHash: string, emailHash: string): Promise<boolean>;
  match(name: string, address: string): Promise<string | null>;
  record(input: BusinessInput, pharmacyId: string): Promise<string>;
}
const headers = {
  "Content-Type": "application/json",
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Cache-Control": "no-store",
};
const reply = (
  status: number,
  code: string,
  extra: Record<string, unknown> = {},
) => new Response(JSON.stringify({ code, ...extra }), { status, headers });
async function hash(value: string, key: string): Promise<string> {
  const encoder = new TextEncoder();
  const cryptoKey = await crypto.subtle.importKey(
    "raw",
    encoder.encode(key),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const result = await crypto.subtle.sign(
    "HMAC",
    cryptoKey,
    encoder.encode(value),
  );
  return Array.from(new Uint8Array(result)).map((x) =>
    x.toString(16).padStart(2, "0")
  ).join("");
}
export function createHandler(
  apiKey: string | undefined,
  store: VerificationStore,
  fetcher: typeof fetch = fetch,
) {
  return async (request: Request): Promise<Response> => {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers });
    }
    if (request.method !== "POST") return reply(405, "method_not_allowed");
    if (!apiKey) return reply(503, "not_configured");
    let input: BusinessInput;
    try {
      const raw = await request.text();
      if (raw.length > 4096) return reply(413, "too_large");
      const value = JSON.parse(raw);
      const keys = [
        "email",
        "pharmacy_name",
        "address",
        "business_number",
        "representative_name",
        "opened_on",
        "accepted_collection_consent",
      ];
      if (
        !value || Array.isArray(value) || Object.keys(value).some((k) =>
          !keys.includes(k)
        ) || keys.slice(0, 6).some((k) => typeof value[k] !== "string") ||
        value.accepted_collection_consent !== true
      ) return reply(422, "invalid_input");
      input = {
        ...value,
        email: value.email.trim().toLowerCase(),
        pharmacy_name: value.pharmacy_name.trim(),
        address: value.address.trim(),
        business_number: value.business_number.replace(/[- ]/g, ""),
        representative_name: value.representative_name.trim(),
        opened_on: value.opened_on.replace(/-/g, ""),
      };
      const date = input.opened_on;
      const parsed = new Date(
        `${date.slice(0, 4)}-${date.slice(4, 6)}-${date.slice(6, 8)}T00:00:00Z`,
      );
      if (
        !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(input.email) ||
        input.email.length > 254 || !/^\d{10}$/.test(input.business_number) ||
        /^0{10}$/.test(input.business_number) || !/^\d{8}$/.test(date) ||
        !Number.isFinite(parsed.getTime()) ||
        parsed.toISOString().slice(0, 10).replaceAll("-", "") !== date ||
        parsed.getTime() > Date.now() || +date.slice(0, 4) < 1900 ||
        input.pharmacy_name.length < 1 || input.pharmacy_name.length > 120 ||
        input.address.length < 1 || input.address.length > 300 ||
        input.representative_name.length < 1 ||
        input.representative_name.length > 80
      ) return reply(422, "invalid_input");
    } catch {
      return reply(422, "invalid_input");
    }
    try {
      const ip = (request.headers.get("x-forwarded-for") ?? "unknown").split(
        ",",
      ).at(-1)!.trim();
      if (
        !await store.reserve(
          await hash(`ip:${ip}`, apiKey),
          await hash(`email:${input.email}`, apiKey),
        )
      ) return reply(429, "rate_limited");
      const pharmacyId = await store.match(input.pharmacy_name, input.address);
      if (!pharmacyId) return reply(422, "pharmacy_not_found");
      const url = new URL(
        "https://api.odcloud.kr/api/nts-businessman/v1/validate",
      );
      url.searchParams.set("serviceKey", apiKey);
      const response = await fetcher(url, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          businesses: [{
            b_no: input.business_number,
            start_dt: input.opened_on,
            p_nm: input.representative_name,
            b_nm: input.pharmacy_name,
            b_adr: input.address,
          }],
        }),
        signal: AbortSignal.timeout(12000),
      });
      if (!response.ok) return reply(503, "lookup_unavailable");
      const data = await response.json();
      if (
        data.status_code !== "OK" || !Array.isArray(data.data) ||
        data.data.length !== 1
      ) return reply(503, "lookup_unavailable");
      const result = data.data[0];
      if (result.b_no !== input.business_number || result.valid !== "01") {
        return reply(422, "business_mismatch");
      }
      if (
        result.status?.b_no !== input.business_number ||
        result.status?.b_stt_cd !== "01"
      ) return reply(422, "business_not_active");
      const expires = await store.record(input, pharmacyId);
      return reply(200, "verified", { verified: true, expires_at: expires });
    } catch {
      return reply(503, "lookup_unavailable");
    }
  };
}
