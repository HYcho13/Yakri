export interface InventorySourceDeps {
  authorize(token: string, pharmacyId: string): Promise<void>;
  fetchRows(pharmacyId: string): Promise<unknown[]>;
  prepare(
    token: string,
    pharmacyId: string,
    items: unknown[],
  ): Promise<unknown>;
}
const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
  "Cache-Control": "no-store",
};
export async function handleInventorySource(
  req: Request,
  deps: InventorySourceDeps,
): Promise<Response> {
  const reply = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers });
  if (req.method === "OPTIONS") return new Response(null, { headers });
  if (req.method !== "POST") return reply({ error: "method_not_allowed" }, 405);
  const token = /^Bearer\s+(.+)$/i.exec(req.headers.get("authorization") ?? "")
    ?.[1];
  if (!token) return reply({ error: "authentication_required" }, 401);
  let pharmacyId: string;
  try {
    const reader = req.body?.getReader();
    const chunks: Uint8Array[] = [];
    let size = 0;
    if (reader) {
      try {
        while (true) {
          const { value, done } = await reader.read();
          if (done) break;
          size += value.byteLength;
          if (size > 1024) {
            await reader.cancel();
            return reply({ error: "invalid_request" }, 400);
          }
          chunks.push(value);
        }
      } finally {
        reader.releaseLock();
      }
    }
    const bytes = new Uint8Array(size);
    let offset = 0;
    for (const chunk of chunks) {
      bytes.set(chunk, offset);
      offset += chunk.byteLength;
    }
    const raw = new TextDecoder("utf-8", { fatal: true }).decode(bytes);
    const body = JSON.parse(raw);
    if (
      !body || Object.keys(body).some((k) => k !== "pharmacy_id") ||
      typeof body.pharmacy_id !== "string" ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(
        body.pharmacy_id,
      )
    ) return reply({ error: "invalid_request" }, 400);
    pharmacyId = body.pharmacy_id;
  } catch {
    return reply({ error: "invalid_request" }, 400);
  }
  try {
    await deps.authorize(token, pharmacyId);
  } catch {
    return reply({ error: "inventory_access_required" }, 403);
  }
  try {
    const items = await deps.fetchRows(pharmacyId);
    if (
      !Array.isArray(items) || items.length < 1 || items.length > 500 ||
      new TextEncoder().encode(JSON.stringify(items)).length > 1048576
    ) return reply({ error: "invalid_connector_rows" }, 502);
    // Fetch may take seconds. Recheck the live assignment before preparing;
    // inventory_prepare also performs its own transactional authorization.
    try {
      await deps.authorize(token, pharmacyId);
    } catch {
      return reply({ error: "inventory_access_required" }, 403);
    }
    const preview = await deps.prepare(token, pharmacyId, items);
    return reply(preview);
  } catch {
    return reply({
      error: "inventory_connector_unavailable",
      message:
        "연동 서버 설정·연결을 확인해 주세요. CSV 가져오기는 별도로 이용할 수 있어요.",
    }, 503);
  }
}
