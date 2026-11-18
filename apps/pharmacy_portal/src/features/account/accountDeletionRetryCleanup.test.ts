// @vitest-environment jsdom
import { expect, it, vi } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import {
  AccountDeletionError,
  SupabaseAccountDeletionRepository,
} from "./accountDeletionRepository";

it("removes only the signed-in account's retry records after server deletion", async () => {
  const signInWithPassword = vi.fn().mockResolvedValue({
    data: { user: { id: "owner-a" } },
    error: null,
  });
  const invoke = vi.fn().mockResolvedValue({ error: null });
  const clear = vi.fn().mockResolvedValue(undefined);
  const client = {
    auth: { signInWithPassword },
    functions: { invoke },
  } as unknown as SupabaseClient;
  await new SupabaseAccountDeletionRepository(client, clear).deleteAccount(
    "qa@example.com",
    "test",
  );
  expect(clear).toHaveBeenCalledWith("owner-a");
  expect(invoke.mock.invocationCallOrder[0]).toBeLessThan(
    clear.mock.invocationCallOrder[0],
  );
});
it("reports server success separately when local cleanup fails", async () => {
  const client = {
    auth: {
      signInWithPassword: vi.fn().mockResolvedValue({
        data: { user: { id: "owner-a" } },
        error: null,
      }),
    },
    functions: { invoke: vi.fn().mockResolvedValue({ error: null }) },
  } as unknown as SupabaseClient;
  const clear = vi.fn().mockRejectedValue(new Error("blocked"));
  await expect(
    new SupabaseAccountDeletionRepository(client, clear).deleteAccount(
      "qa@example.com",
      "test",
    ),
  )
    .rejects.toMatchObject(
      { serverDeleted: true, name: "AccountDeletionError" } satisfies Partial<
        AccountDeletionError
      >,
    );
});
