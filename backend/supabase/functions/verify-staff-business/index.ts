import { createHandler, type VerificationStore } from "./verify.ts";
const base = Deno.env.get("SUPABASE_URL")!;
const secret = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
async function rpc(name: string, body: Record<string, unknown>) {
  const response = await fetch(`${base}/rest/v1/rpc/${name}`, {
    method: "POST",
    headers: {
      apikey: secret,
      Authorization: `Bearer ${secret}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(10000),
  });
  if (!response.ok) throw new Error("verification_store_unavailable");
  return response.json();
}
const store: VerificationStore = {
  reserve: (actorHash, emailHash) =>
    rpc("reserve_staff_business_lookup", {
      actor_hash: actorHash,
      email_hash: emailHash,
    }),
  match: (name, address) =>
    rpc("match_staff_business_pharmacy", {
      pharmacy_name: name,
      pharmacy_address: address,
    }),
  record: (input, id) =>
    rpc("record_staff_business_verification", {
      verified_email: input.email,
      verified_pharmacy_id: id,
      verified_business_number: input.business_number,
    }),
};
Deno.serve(createHandler(Deno.env.get("NTS_API_KEY"), store));
