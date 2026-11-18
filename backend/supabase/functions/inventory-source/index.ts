import { createClient } from "npm:@supabase/supabase-js@2.116.0";
import { handleInventorySource } from "./handler.ts";
import { readConnectorInventory } from "./connector.ts";
const base = Deno.env.get("SUPABASE_URL")!;
const key = Deno.env.get("SUPABASE_ANON_KEY") ??
  Object.values(
    JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") ?? "{}"),
  )[0] as string;
function client(token: string) {
  return createClient(base, key, {
    auth: { persistSession: false, autoRefreshToken: false },
    global: { headers: { Authorization: `Bearer ${token}` } },
  });
}
Deno.serve((request) =>
  handleInventorySource(request, {
    async authorize(token, pharmacyId) {
      const c = client(token);
      const { data: user, error: authError } = await c.auth.getUser(token);
      if (authError || !user.user?.email_confirmed_at) {
        throw Error("unauthenticated");
      }
      const { data, error } = await c.rpc("inventory_access", {
        selected_pharmacy_id: pharmacyId,
      });
      if (error || data !== true) throw Error("unauthorized");
    },
    async fetchRows(pharmacyId) {
      // Vendor API source stays disabled until the source schema/contract and
      // an actual vendor agreement are in place. Never label it as CSV/demo.
      return await readConnectorInventory(
        {
          url: Deno.env.get("INVENTORY_CONNECTOR_URL") ?? "",
          key: Deno.env.get("INVENTORY_CONNECTOR_KEY") ?? "",
          pharmacyId: Deno.env.get("INVENTORY_CONNECTOR_PHARMACY_ID") ?? "",
          allowedHosts:
            (Deno.env.get("INVENTORY_CONNECTOR_ALLOWED_HOSTS") ?? "")
              .split(",").map((host) => host.trim()).filter(Boolean),
          source: "mysql_demo",
          localTest: Deno.env.get("INVENTORY_LOCAL_TEST") === "true",
        },
        pharmacyId,
        {
          fetch,
          async resolve(hostname) {
            const results = await Promise.allSettled([
              Deno.resolveDns(hostname, "A"),
              Deno.resolveDns(hostname, "AAAA"),
            ]);
            return results.flatMap((result) =>
              result.status === "fulfilled" ? result.value : []
            );
          },
        },
      );
    },
    async prepare(token, pharmacyId, items) {
      const { data, error } = await client(token).rpc("inventory_prepare", {
        selected_pharmacy_id: pharmacyId,
        items,
        source_kind: "mysql_demo",
      });
      if (error) throw Error("preview unavailable");
      return data;
    },
  })
);
