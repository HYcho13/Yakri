import type { InventoryRepository, InventoryRow } from "./inventoryRepository";

type Scan = { total: number; zero: number; stale: number; flagged: InventoryRow[] };

export async function scanInventory(
  repository: Pick<InventoryRepository, "list">,
  pharmacyId: string,
  isCurrent: () => boolean,
): Promise<Scan | undefined> {
  const codes = new Set<string>();
  const flagged: InventoryRow[] = [];
  let total: number | undefined, zero = 0, stale = 0;
  do {
    if (!isCurrent()) return;
    if (codes.size > 100000) throw new Error("Inventory offset exceeds API limit");
    const page = await repository.list(pharmacyId, "", codes.size);
    if (!isCurrent()) return;
    total ??= page.total;
    if (page.total !== total || (!page.rows.length && codes.size < total)) {
      throw new Error("Inventory changed during the scan");
    }
    for (const row of page.rows) {
      if (codes.has(row.product_code)) throw new Error("Inventory changed during the scan");
      codes.add(row.product_code);
      if (row.quantity === 0) zero++;
      if (row.is_stale) stale++;
      if (row.quantity === 0 || row.is_stale) flagged.push(row);
    }
    if (codes.size > total) throw new Error("Unexpected inventory count");
  } while (codes.size < total);
  return { total, zero, stale, flagged };
}
