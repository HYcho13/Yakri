import { handleMaintenance } from "./maintenance.ts";
const request = new Request("https://example.test", { method: "POST" });
Deno.test("maintenance requires its Vault-backed credential and never exposes candidates", async () => {
  let queried = false;
  const result = await handleMaintenance(request, "bad", {
    authorize: async () => false,
    candidates: async () => {
      queried = true;
      return [];
    },
    remove: async () => {},
  });
  if (result.status !== 401 || queried) {
    throw new Error("Unauthorized maintenance");
  }
});
Deno.test("maintenance removes only bounded validated orphan paths and reports aggregate counts", async () => {
  const path =
    "11111111-1111-4111-8111-111111111111/22222222-2222-4222-8222-222222222222.png";
  const removed: string[] = [];
  const result = await handleMaintenance(request, "worker", {
    authorize: async () => true,
    candidates: async () => [path, "../other-bucket"],
    remove: async (p) => {
      removed.push(p);
    },
  });
  const text = await result.text();
  if (
    removed.length !== 1 || removed[0] !== path || text.includes(path) ||
    result.status !== 503
  ) throw new Error("Maintenance isolation");
});
