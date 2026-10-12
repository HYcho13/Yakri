import { createClient } from "npm:@supabase/supabase-js@2.116.0";
import { handleAccountDeletion } from "./account_deletion.ts";

function firstConfiguredKey(jsonName: string, legacyName: string): string {
  const encoded = Deno.env.get(jsonName);
  if (encoded != null) {
    try {
      const values = Object.values(
        JSON.parse(encoded) as Record<string, unknown>,
      );
      const key = values.find((value): value is string =>
        typeof value === "string" && value.length > 0
      );
      if (key != null) return key;
    } catch {
      // Fall through to the legacy environment variable.
    }
  }
  const legacy = Deno.env.get(legacyName);
  if (legacy == null || legacy.length === 0) {
    throw new Error(`Missing ${jsonName}`);
  }
  return legacy;
}

const supabaseUrl = Deno.env.get("SUPABASE_URL");
if (supabaseUrl == null || supabaseUrl.length === 0) {
  throw new Error("Missing SUPABASE_URL");
}

const publishableKey = firstConfiguredKey(
  "SUPABASE_PUBLISHABLE_KEYS",
  "SUPABASE_ANON_KEY",
);
const secretKey = firstConfiguredKey(
  "SUPABASE_SECRET_KEYS",
  "SUPABASE_SERVICE_ROLE_KEY",
);
const clientOptions = {
  auth: { autoRefreshToken: false, persistSession: false },
} as const;

Deno.serve((request) =>
  handleAccountDeletion(request, {
    async getAuthenticatedUser(accessToken) {
      const client = createClient(supabaseUrl, publishableKey, clientOptions);
      const { data, error } = await client.auth.getUser(accessToken);
      if (error != null || data.user == null) {
        throw error ?? new Error("User not found");
      }
      return { id: data.user.id, email: data.user.email ?? null };
    },
    async verifyPassword(email, password) {
      const client = createClient(supabaseUrl, publishableKey, clientOptions);
      const { data, error } = await client.auth.signInWithPassword({
        email,
        password,
      });
      if (error != null || data.user == null) {
        throw error ??
          new Error("Verification failed");
      }
      return data.user.id;
    },
    async cancelOpenInquiries(userId) {
      const admin = createClient(supabaseUrl, secretKey, clientOptions);
      const { error } = await admin
        .from("inquiries")
        .update({ status: "cancelled", closed_at: new Date().toISOString() })
        .eq("user_id", userId)
        .eq("status", "open");
      if (error != null) throw error;
    },
    async revokeSessions(accessToken) {
      const admin = createClient(supabaseUrl, secretKey, clientOptions);
      const { error } = await admin.auth.admin.signOut(accessToken, "global");
      if (error != null) throw error;
    },
    async deleteUser(userId) {
      const admin = createClient(supabaseUrl, secretKey, clientOptions);
      // Remove private evidence through Storage API, never by deleting metadata in SQL.
      for (const bucketName of ["staff-evidence", "consent-signatures"]) {
        const bucket = admin.storage.from(bucketName);
        // Delete pages from offset zero so removing a page never skips objects.
        while (true) {
          const { data: files, error: listError } = await bucket.list(userId, {
            limit: 100,
          });
          if (listError) throw listError;
          if (!files?.length) break;
          const { error: removeError } = await bucket.remove(
            files.map((file) => `${userId}/${file.name}`),
          );
          if (removeError) throw removeError;
        }
      }
      const { error } = await admin.auth.admin.deleteUser(userId);
      if (error != null) throw error;
    },
  })
);
