import { handleMaintenance } from "./maintenance.ts";
import { createClient } from "npm:@supabase/supabase-js@2.116.0";
import { handleEvidence } from "./handler.ts";
function key(jsonName: string, legacy: string) {
  const value = Deno.env.get(jsonName);
  if (value) {
    const found = Object.values(JSON.parse(value)).find((v) =>
      typeof v === "string" && v.length > 0
    );
    if (typeof found === "string") return found;
  }
  const fallback = Deno.env.get(legacy);
  if (!fallback) throw new Error("Missing server configuration");
  return fallback;
}
const url = Deno.env.get("SUPABASE_URL")!;
const options = { auth: { persistSession: false, autoRefreshToken: false } };
const userClient = createClient(
  url,
  key("SUPABASE_PUBLISHABLE_KEYS", "SUPABASE_ANON_KEY"),
  options,
);
const admin = createClient(
  url,
  key("SUPABASE_SECRET_KEYS", "SUPABASE_SERVICE_ROLE_KEY"),
  options,
);
const bucket = admin.storage.from("consent-signatures");
Deno.serve((request) => {
  const token =
    /^Bearer\s+(.+)$/i.exec(request.headers.get("authorization") ?? "")?.[1] ??
      "";
  if (token.startsWith("consent-maintenance.")) {
    return handleMaintenance(request, token, {
      async authorize(worker_token) {
        const { data, error } = await admin.rpc(
          "consent_evidence_maintenance_authorize",
          { worker_token },
        );
        return !error && data === true;
      },
      async candidates() {
        const { data, error } = await admin.rpc(
          "consent_evidence_orphan_paths",
        );
        if (error) throw error;
        return data as string[];
      },
      async remove(path) {
        const { error } = await bucket.remove([path]);
        if (error) throw error;
      },
    });
  }
  return handleEvidence(request, {
    async authenticate(token) {
      const { data, error } = await userClient.auth.getUser(token);
      if (error || !data.user?.email_confirmed_at) {
        throw new Error("Unauthenticated");
      }
      const part = token.split(".")[1].replaceAll("-", "+").replaceAll(
        "_",
        "/",
      );
      const claims = JSON.parse(atob(part));
      if (typeof claims.session_id !== "string") {
        throw new Error("Inactive session");
      }
      return { id: data.user.id, sessionId: claims.session_id };
    },
    async rpc(name, args) {
      const { data, error } = await admin.rpc(name, args);
      if (error) throw error;
      return data;
    },
    async upload(path, png) {
      const { error } = await bucket.upload(path, png, {
        contentType: "image/png",
        upsert: false,
      });
      if (error) throw error;
    },
    async download(path) {
      const { data, error } = await bucket.download(path);
      if (error || !data) throw error ?? new Error("Unavailable");
      return new Uint8Array(await data.arrayBuffer());
    },
    async remove(path) {
      const { error } = await bucket.remove([path]);
      if (error) throw error;
    },
  });
});
