// @vitest-environment jsdom
import { describe, expect, it, vi } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import type { PendingProjectRequests } from "./pendingProjectRequests";
import { BrowserPendingProjectRequests } from "./pendingProjectRequests";
import { SupabaseProjectPharmacyRepository } from "./projectPharmacyRepository";
const medicine = {
  productCode: "fixture-code",
  displayName: "Synthetic medicine",
  ingredientName: null,
  dosageForm: null,
  strength: null,
  manufacturer: null,
};
function memoryPending(): PendingProjectRequests & {
  owners: string[];
  acks: string[];
} {
  const entries = new Map<string, { id: string; token: string }>();
  return {
    owners: [],
    acks: [],
    async send(owner, request, operation) {
      this.owners.push(owner);
      const key = owner + JSON.stringify(request);
      let credential = entries.get(key);
      if (!credential) {
        credential = { id: `id-${owner}`, token: `token-${owner}` };
        entries.set(key, credential);
      }
      return (await operation(credential)).value;
    },
    async acknowledge(owner, id) {
      this.acks.push(`${owner}:${id}`);
    },
    async clearUnresolved() {},
    async removeAccount() {},
  };
}
describe("project inquiry idempotency boundary", () => {
  it("pins expected owner and never falls back to the old RPC after an account switch", async () => {
    let account = "owner-a";
    const store = memoryPending();
    const rpc = vi.fn(async (_name, args) => {
      account = "owner-b";
      return args.expected_owner !== account
        ? {
          data: null,
          error: { message: "authentication_and_request_id_required" },
        }
        : { data: { id: "result" }, error: null };
    });
    const client = {
      auth: {
        getUser: async () => ({ data: { user: { id: account } }, error: null }),
      },
      rpc,
    } as unknown as SupabaseClient;
    const repo = new SupabaseProjectPharmacyRepository(client, store);
    await expect(repo.send("synthetic-pharmacy", medicine)).rejects.toThrow();
    expect(store.owners).toEqual(["owner-a"]);
    expect(rpc).toHaveBeenCalledTimes(1);
    expect(rpc.mock.calls[0][0]).toBe("create_project_inquiry_v2");
    expect(rpc.mock.calls[0][1]).toMatchObject({
      expected_owner: "owner-a",
      request_id: "id-owner-a",
      request_token: "token-owner-a",
    });
    await repo.acknowledge("receipt", "owner-a");
    expect(store.acks).toEqual([]);
    await expect(repo.clearUnresolved("owner-a")).rejects.toThrow(
      /계정이 변경/,
    );
  });
  it("keeps the old owner's pending receipt and suppresses a response arriving after account switch", async () => {
    let account = "owner-a";
    const store = memoryPending();
    const rpc = vi.fn(async () => {
      account = "owner-b";
      return { data: { id: "result" }, error: null };
    });
    const client = {
      auth: {
        getUser: async () => ({ data: { user: { id: account } }, error: null }),
      },
      rpc,
    } as unknown as SupabaseClient;
    const repo = new SupabaseProjectPharmacyRepository(client, store);
    await expect(repo.send("synthetic-pharmacy", medicine)).rejects.toThrow(
      /계정이 변경/,
    );
    expect(store.owners).toEqual(["owner-a"]);
    expect(store.acks).toEqual([]);
    await repo.acknowledge("result", "owner-a");
    expect(store.acks).toEqual([]);
  });
  it("does not send or create pending storage when authentication is absent", async () => {
    const store = memoryPending();
    const rpc = vi.fn();
    const client = {
      auth: { getUser: async () => ({ data: { user: null }, error: null }) },
      rpc,
    } as unknown as SupabaseClient;
    await expect(
      new SupabaseProjectPharmacyRepository(client, store).send(
        "pharmacy",
        medicine,
      ),
    ).rejects.toThrow(/로그인/);
    expect(store.owners).toHaveLength(0);
    expect(rpc).not.toHaveBeenCalled();
  });
  it("fails closed without browser storage capabilities", async () => {
    const operation = vi.fn();
    await expect(
      new BrowserPendingProjectRequests().send(
        "owner",
        { fixture: true },
        operation,
      ),
    ).rejects.toThrow();
    expect(operation).not.toHaveBeenCalled();
  });
});
