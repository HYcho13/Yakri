import { expect, it, vi } from "vitest";
import type { InventoryRow } from "./inventoryRepository";
import { scanInventory } from "./scanInventory";

function row(code: string, quantity: number, stale = false): InventoryRow {
  return { product_code: code, display_name: code, quantity, is_stale: stale, unit: "정", as_of: "2026-12-07" };
}

it("checks later pages and counts a stale zero-stock row once in the flagged list", async () => {
  const firstPage = Array.from({ length: 50 }, (_, index) => row(String(index), 1));
  const last = row("50", 0, true);
  const list = vi.fn().mockResolvedValueOnce({ rows: firstPage, total: 51 })
    .mockResolvedValueOnce({ rows: [last], total: 51 });
  await expect(scanInventory({ list }, "pharmacy", () => true)).resolves.toEqual({
    total: 51, zero: 1, stale: 1, flagged: [last],
  });
  expect(list.mock.calls).toEqual([["pharmacy", "", 0], ["pharmacy", "", 50]]);
});

it("discards results after the selected pharmacy changes", async () => {
  let current = true;
  const list = vi.fn(async () => {
    current = false;
    return { rows: [row("51", 0)], total: 2 };
  });
  await expect(scanInventory({ list }, "pharmacy", () => current)).resolves.toBeUndefined();
  expect(list).toHaveBeenCalledTimes(1);
});

it("rejects an incomplete scan when the next page repeats a product", async () => {
  const list = vi.fn().mockResolvedValue({ rows: [row("51", 0)], total: 2 });
  await expect(scanInventory({ list }, "pharmacy", () => true)).rejects.toThrow("changed");
});
