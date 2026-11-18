import { timingSafeEqual } from "node:crypto";
export function inventoryHandler({ key, pharmacyId, readRows }) {
  return async (req, res) => {
    const send = (status, data) => {
      res.writeHead(status, {
        "content-type": "application/json",
        "cache-control": "no-store",
      });
      res.end(JSON.stringify(data));
    };
    if (req.method !== "GET") return send(405, { error: "method_not_allowed" });
    if (req.url === "/health") {
      return send(200, { service: "synthetic-inventory-gateway" });
    }
    const match = /^\/v1\/pharmacies\/([a-f0-9-]{36})\/inventory$/i.exec(
      req.url ?? "",
    );
    if (!match) return send(404, { error: "not_found" });
    const supplied = req.headers["x-inventory-key"];
    if (
      typeof supplied !== "string" ||
      Buffer.byteLength(supplied) !== Buffer.byteLength(key) ||
      !timingSafeEqual(Buffer.from(supplied), Buffer.from(key))
    ) return send(401, { error: "unauthorized" });
    if (match[1] !== pharmacyId) {
      return send(403, { error: "pharmacy_scope_required" });
    }
    try {
      const rows = await readRows(pharmacyId);
      if (
        !Array.isArray(rows) || !rows.length || rows.length > 500 ||
        Buffer.byteLength(JSON.stringify(rows)) > 1048576
      ) return send(422, { error: "row_limit_exceeded" });
      return send(200, { source: "mysql_demo", pharmacy_id: pharmacyId, rows });
    } catch {
      return send(503, { error: "inventory_unavailable" });
    }
  };
}
