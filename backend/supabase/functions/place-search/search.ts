type Place = {
  name: string;
  address: string;
  category: string;
  latitude: number;
  longitude: number;
};

const base = "https://dapi.kakao.com/v2/local/search";
const headers = {
  "Content-Type": "application/json; charset=utf-8",
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, apikey, x-client-info, content-type",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
  "Cache-Control": "no-store",
};

function normalize(
  row: Record<string, unknown>,
  kind: "address" | "keyword",
): Place | null {
  const name = String(
    kind === "address" ? row.address_name ?? "" : row.place_name ?? "",
  ).trim();
  const address = String(
    kind === "address"
      ? row.address_name ?? ""
      : row.road_address_name || row.address_name || "",
  ).trim();
  const latitude = Number(row.y);
  const longitude = Number(row.x);
  if (
    !name || !address || !Number.isFinite(latitude) ||
    !Number.isFinite(longitude) ||
    latitude < 33 || latitude > 39 || longitude < 124 || longitude > 132
  ) return null;
  return {
    name,
    address,
    category: kind === "address"
      ? "주소"
      : String(row.category_group_name || "장소"),
    latitude,
    longitude,
  };
}

export async function searchPlaces(
  query: string,
  key: string,
  fetcher: typeof fetch = fetch,
): Promise<Place[]> {
  const sources = ["address", "keyword"] as const;
  const pages = await Promise.all(sources.map(async (kind) => {
    const url = new URL(`${base}/${kind}.json`);
    url.searchParams.set("query", query);
    url.searchParams.set("size", kind === "address" ? "30" : "15");
    const response = await fetcher(url, {
      headers: { Authorization: `KakaoAK ${key}` },
      signal: AbortSignal.timeout(8000),
    });
    if (!response.ok) throw new Error("upstream");
    const data = await response.json();
    if (!Array.isArray(data?.documents)) throw new Error("invalid_upstream");
    return data.documents.map((row: Record<string, unknown>) =>
      normalize(row, kind)
    )
      .filter((item: Place | null): item is Place => item !== null);
  }));
  const seen = new Set<string>();
  return pages.flat().filter((item) => {
    const identity = `${item.name}|${item.latitude}|${item.longitude}`;
    if (seen.has(identity)) return false;
    seen.add(identity);
    return true;
  }).slice(0, 30);
}

export function createHandler(
  key: string | undefined,
  fetcher: typeof fetch = fetch,
) {
  return async (request: Request): Promise<Response> => {
    const reply = (data: unknown, status = 200) =>
      new Response(JSON.stringify(data), { status, headers });
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers });
    }
    if (request.method !== "GET") {
      return reply({ code: "method_not_allowed" }, 405);
    }
    const query = new URL(request.url).searchParams.get("query")?.trim() ?? "";
    if (
      query.length < 2 || query.length > 50 || /[\u0000-\u001f]/.test(query)
    ) {
      return reply({ code: "invalid_query" }, 400);
    }
    if (!key?.trim()) return reply({ code: "not_configured" }, 503);
    try {
      return reply({ items: await searchPlaces(query, key, fetcher) });
    } catch {
      // Do not log the query, URL, key or response body.
      return reply({ code: "source_unavailable" }, 503);
    }
  };
}
