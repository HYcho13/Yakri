import { afterEach, expect, it, vi } from "vitest";
import { createConfiguredPatientRepository } from "./patientRepository";

const { rpc } = vi.hoisted(() => ({ rpc: vi.fn() }));
vi.mock("../../services/supabaseClient", () => ({
  sharedSupabaseClient: () => ({ rpc }),
}));

afterEach(() => {
  vi.unstubAllEnvs();
  rpc.mockReset();
});

it("coalesces overlapping catalog searches and allows retries after failure", async () => {
  vi.stubEnv("VITE_SUPABASE_URL", "https://example.invalid");
  vi.stubEnv("VITE_SUPABASE_PUBLISHABLE_KEY", "test");
  const repository = createConfiguredPatientRepository()!;
  rpc.mockResolvedValueOnce({ error: new Error("offline") })
    .mockResolvedValueOnce({ data: [] });

  const results = await Promise.allSettled([
    repository.searchMedicines("시연 품목"),
    repository.searchMedicines("  시연 품목 "),
  ]);
  expect(results.map(result => result.status)).toEqual(["rejected", "rejected"]);
  expect(rpc).toHaveBeenCalledTimes(1);
  await expect(repository.searchMedicines("시연 품목")).resolves.toEqual([]);
  expect(rpc).toHaveBeenCalledTimes(2);
});
