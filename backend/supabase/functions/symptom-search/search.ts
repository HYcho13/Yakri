export const symptoms = [
  "두통",
  "치통",
  "근육통",
  "생리통",
  "속쓰림",
  "변비",
  "발열",
  "콧물",
  "코막힘",
  "기침",
  "가래",
  "인후통",
  "소화불량",
  "복부팽만",
  "설사",
  "재채기",
  "가려움",
  "벌레 물림",
  "멀미",
  "구내염",
] as const;
export const sourceUrl = "https://www.data.go.kr/data/15075057/openapi.do";
const endpoint =
  "https://apis.data.go.kr/1471000/DrbEasyDrugInfoService/getDrbEasyDrugList";

export function plainText(value: unknown): string {
  if (typeof value !== "string") return "";
  return value.replace(/<[^>]*>/g, " ")
    .replace(/&#(x[0-9a-f]+|[0-9]+);/gi, (_, n: string) => {
      const code = n[0].toLowerCase() === "x"
        ? parseInt(n.slice(1), 16)
        : parseInt(n, 10);
      return code <= 0x10ffff ? String.fromCodePoint(code) : "";
    })
    .replace(/&nbsp;/g, " ").replace(/&lt;/g, "<").replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&amp;/g, "&")
    .replace(/\s+/g, " ").trim();
}

export function imageUrl(value: unknown): string {
  if (typeof value !== "string" || !value.trim()) return "";
  try {
    const url = new URL(value.trim());
    if (!["http:", "https:"].includes(url.protocol) || url.hostname !== "nedrug.mfds.go.kr" || url.username || url.password) return "";
    url.protocol = "https:";
    return url.toString();
  } catch { return ""; }
}

export async function searchEfficacy(
  symptom: string,
  key: string,
  fetcher: typeof fetch = fetch,
) {
  if (!symptoms.some((value) => value === symptom)) {
    throw new Error("unsupported");
  }
  const items = new Map<string, Record<string, string>>();
  let expectedTotal: number | undefined;
  let received = 0;
  const signal = AbortSignal.timeout(25000);
  for (let page = 1; page <= 20; page++) {
    const url = new URL(endpoint);
    // Accept either portal key form; URLSearchParams performs encoding once.
    let decodedKey = key;
    try {
      decodedKey = decodeURIComponent(key);
    } catch { /* Raw key. */ }
    url.search = new URLSearchParams({
      serviceKey: decodedKey,
      efcyQesitm: symptom,
      type: "json",
      pageNo: String(page),
      numOfRows: "100",
    }).toString();
    const response = await fetcher(url, { signal });
    if (!response.ok) throw new Error("upstream");
    const data = await response.json();
    if (data?.header?.resultCode !== "00") throw new Error("upstream");
    const total = Number(data?.body?.totalCount);
    if (!Number.isInteger(total) || total < 0 || total > 2000) {
      throw new Error("incomplete");
    }
    if (expectedTotal !== undefined && expectedTotal !== total) {
      throw new Error("incomplete");
    }
    expectedTotal = total;
    const rows = data.body.items ?? [];
    if (!Array.isArray(rows)) throw new Error("upstream");
    received += rows.length;
    for (const row of rows) {
      const itemSeq = String(row.itemSeq ?? "");
      const itemName = plainText(row.itemName);
      const efficacy = plainText(row.efcyQesitm);
      if (!/^\d+$/.test(itemSeq) || !itemName || !efficacy) {
        throw new Error("upstream");
      }
      if (!efficacy.includes(symptom)) continue;
      const normalized = {
        itemSeq,
        itemName,
        efficacy,
        manufacturer: plainText(row.entpName),
        warning: plainText(row.atpnWarnQesitm),
        precautions: plainText(row.atpnQesitm),
        interactions: plainText(row.intrcQesitm),
        sideEffects: plainText(row.seQesitm),
        updatedAt: plainText(row.updateDe),
      };
      const existing = items.get(itemSeq);
      if (existing && JSON.stringify(Object.fromEntries(Object.entries(existing).filter(([key]) => key !== "imageUrl"))) !== JSON.stringify(normalized)) {
        throw new Error("incomplete");
      }
      items.set(itemSeq, { ...normalized, imageUrl: [existing?.imageUrl, imageUrl(row.itemImage)].filter(Boolean).sort()[0] ?? "" });
    }
    if (received === total) {
      return {
        symptom,
        sourceUrl,
        fetchedAt: new Date().toISOString(),
        items: [...items.values()].sort((a, b) =>
          a.itemName.localeCompare(b.itemName, "ko") ||
          a.itemSeq.localeCompare(b.itemSeq)
        ),
      };
    }
    if (received > total || rows.length === 0) throw new Error("incomplete");
  }
  throw new Error("incomplete");
}

export function createHandler(
  key: string | undefined,
  fetcher: typeof fetch = fetch,
) {
  const pending = new Map<
    string,
    Promise<Awaited<ReturnType<typeof searchEfficacy>>>
  >();
  const cache = new Map<
    string,
    { time: number; result: Awaited<ReturnType<typeof searchEfficacy>> }
  >();
  const headers = {
    "Content-Type": "application/json; charset=utf-8",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers":
      "authorization, apikey, x-client-info, content-type",
    "Access-Control-Allow-Methods": "GET, OPTIONS",
    "Cache-Control": "no-store",
  };
  return async (request: Request): Promise<Response> => {
    const reply = (data: unknown, status = 200) =>
      new Response(JSON.stringify(data), { status, headers });
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers });
    }
    if (request.method !== "GET") {
      return reply({ code: "method_not_allowed" }, 405);
    }
    const symptom = new URL(request.url).searchParams.get("symptom") ?? "";
    if (!symptoms.some((value) => value === symptom)) {
      return reply({ code: "unsupported_symptom" }, 400);
    }
    if (!key?.trim()) return reply({ code: "not_configured" }, 503);
    const cached = cache.get(symptom);
    if (cached && Date.now() - cached.time < 3600000) {
      return reply(cached.result);
    }
    try {
      let operation = pending.get(symptom);
      if (!operation) {
        operation = searchEfficacy(symptom, key, fetcher);
        pending.set(symptom, operation);
      }
      const result = await operation;
      cache.set(symptom, { time: Date.now(), result });
      return reply(result);
    } catch (error) {
      // Never log the upstream URL (contains a secret) or turn errors into empty results.
      const reason = error instanceof Error &&
          ["upstream", "incomplete"].includes(error.message)
        ? error.message
        : error instanceof Error
        ? error.name
        : "unknown";
      console.warn("MFDS source failure", reason);
      return reply({ code: "source_unavailable" }, 503);
    } finally {
      pending.delete(symptom);
    }
  };
}
