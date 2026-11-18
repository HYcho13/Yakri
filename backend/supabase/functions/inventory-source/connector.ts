/** Server-only, read-only gateway boundary. No client-provided hosts or keys. */
export type ConnectorSource = "mysql_demo" | "vendor_api";
export type ConnectorRow = {
  product_code: string;
  display_name: string;
  quantity: string;
  unit: string;
  as_of: string;
};
export type ConnectorConfig = {
  url: string;
  key: string;
  pharmacyId: string;
  allowedHosts: string[];
  source: ConnectorSource;
  localTest?: boolean;
};
export type ConnectorTransport = {
  fetch: typeof fetch;
  resolve: (hostname: string) => Promise<string[]>;
  timeoutMs?: number;
};
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const localHosts = new Set([
  "host.docker.internal",
  "inventory-connector",
  "127.0.0.1",
  "localhost",
]);
const maxBytes = 1048576;

export function isPublicConnectorAddress(address: string): boolean {
  if (address.includes(":")) {
    if (!/^[a-f0-9:]+$/i.test(address)) return false;
    try {
      new URL(`http://[${address}]/`);
    } catch {
      return false;
    }
    // Global-unicast only. Reject mapped/compatible IPv4, ULA, loopback,
    // link-local, multicast, documentation and Teredo/6to4 translation ranges.
    return /^[23][0-9a-f]{3}:/i.test(address) &&
      !/^(?:2001:(?:0{1,4}|0?db8|0?2|[12][0-9a-f]):|2002:)/i.test(address);
  }
  const octets = address.split(".");
  if (octets.length !== 4 || octets.some((p) => !/^\d{1,3}$/.test(p))) {
    return false;
  }
  const [a, b, c] = octets.map(Number);
  if (octets.some((p) => Number(p) > 255)) return false;
  return !(a === 0 || a === 10 || a === 127 || a >= 224 ||
    (a === 100 && b >= 64 && b <= 127) ||
    (a === 169 && b === 254) || (a === 172 && b >= 16 && b <= 31) ||
    (a === 192 && (b === 0 || b === 168 || (b === 88 && c === 99))) ||
    (a === 198 && (b === 18 || b === 19 || (b === 51 && c === 100))) ||
    (a === 203 && b === 0 && c === 113));
}

function gatewayUrl(config: ConnectorConfig, pharmacyId: string): URL {
  if (
    !uuid.test(pharmacyId) || !uuid.test(config.pharmacyId) ||
    pharmacyId !== config.pharmacyId || config.key.length < 32 ||
    /[\r\n]/.test(config.key)
  ) throw Error("invalid connector configuration");
  const url = new URL(config.url);
  if (
    url.username || url.password || url.search || url.hash ||
    !["", "/"].includes(url.pathname)
  ) throw Error("invalid connector configuration");
  const local = config.localTest === true && url.protocol === "http:" &&
    localHosts.has(url.hostname);
  if (!local) {
    if (
      url.protocol !== "https:" || (url.port && url.port !== "443") ||
      !config.allowedHosts.includes(url.hostname) ||
      !/^[a-z0-9](?:[a-z0-9.-]*[a-z0-9])?\.[a-z]{2,}$/i.test(url.hostname) ||
      /(?:^|\.)(?:localhost|local|internal|test|invalid|example)$/i.test(
        url.hostname,
      )
    ) {
      throw Error("invalid connector configuration");
    }
  }
  url.pathname = `/v1/pharmacies/${encodeURIComponent(pharmacyId)}/inventory`;
  return url;
}

export function validateConnectorPayload(
  body: unknown,
  pharmacyId: string,
  expectedSource: ConnectorSource,
): ConnectorRow[] {
  if (!body || typeof body !== "object" || Array.isArray(body)) {
    throw Error("invalid connector payload");
  }
  const data = body as Record<string, unknown>;
  if (
    Object.keys(data).some((key) =>
      !["source", "pharmacy_id", "rows"].includes(key)
    ) ||
    data.source !== expectedSource || data.pharmacy_id !== pharmacyId ||
    !Array.isArray(data.rows) || data.rows.length < 1 || data.rows.length > 500
  ) {
    throw Error("invalid connector payload");
  }
  const seen = new Set<string>();
  return data.rows.map((value) => {
    if (!value || typeof value !== "object" || Array.isArray(value)) {
      throw Error("invalid connector row");
    }
    const row = value as Record<string, unknown>;
    const fields = [
      "product_code",
      "display_name",
      "quantity",
      "unit",
      "as_of",
    ];
    if (
      Object.keys(row).length !== fields.length ||
      Object.keys(row).some((key) => !fields.includes(key))
    ) throw Error("invalid connector row");
    for (
      const [field, limit] of [["product_code", 80], ["display_name", 240], [
        "unit",
        20,
      ], ["as_of", 40]] as const
    ) {
      const value = row[field];
      if (
        typeof value !== "string" || !value.trim() || value !== value.trim() ||
        value.length > limit || Array.from(value).some((character) =>
          character.charCodeAt(0) < 32 || character.charCodeAt(0) === 127
        )
      ) {
        throw Error("invalid connector row");
      }
    }
    const quantity = row.quantity;
    if (
      !((typeof quantity === "string" &&
        /^(?:0|[1-9]\d{0,9})$/.test(quantity)) ||
        (typeof quantity === "number" && Number.isInteger(quantity))) ||
      Number(quantity) < 0 || Number(quantity) > 1e9
    ) throw Error("invalid connector row");
    const asOf = row.as_of as string;
    if (
      !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{1,6})?(?:Z|[+-]\d{2}:\d{2})$/
        .test(asOf) ||
      !Number.isFinite(Date.parse(asOf))
    ) throw Error("invalid connector row");
    const code = row.product_code as string;
    if (seen.has(code)) throw Error("duplicate connector product");
    seen.add(code);
    return {
      product_code: code,
      display_name: row.display_name as string,
      quantity: String(quantity),
      unit: row.unit as string,
      as_of: asOf,
    };
  });
}

function withinAbortBudget<T>(
  operation: Promise<T>,
  signal: AbortSignal,
): Promise<T> {
  if (signal.aborted) return Promise.reject(Error("connector timeout"));
  return new Promise<T>((resolve, reject) => {
    const abort = () => reject(Error("connector timeout"));
    signal.addEventListener("abort", abort, { once: true });
    operation.then((result) => {
      signal.removeEventListener("abort", abort);
      resolve(result);
    }, (error) => {
      signal.removeEventListener("abort", abort);
      reject(error);
    });
  });
}

export async function readConnectorInventory(
  config: ConnectorConfig,
  pharmacyId: string,
  transport: ConnectorTransport,
): Promise<ConnectorRow[]> {
  const url = gatewayUrl(config, pharmacyId);
  const controller = new AbortController();
  const timeout = setTimeout(
    () => controller.abort(),
    transport.timeoutMs ?? 6000,
  );
  let response: Response | undefined;
  try {
    if (
      !(config.localTest === true && url.protocol === "http:" &&
        localHosts.has(url.hostname))
    ) {
      // The deployment operator must control both this allowlisted gateway and
      // its DNS. This check also rejects accidental private DNS destinations;
      // network egress policy is the final defense against DNS rebinding.
      const addresses = await withinAbortBudget(
        transport.resolve(url.hostname),
        controller.signal,
      );
      if (
        !addresses.length ||
        addresses.some((ip) => !isPublicConnectorAddress(ip))
      ) throw Error("private connector address");
    }
    response = await withinAbortBudget(
      transport.fetch(url, {
        method: "GET",
        headers: { "X-Inventory-Key": config.key, Accept: "application/json" },
        redirect: "error",
        signal: controller.signal,
      }),
      controller.signal,
    );
    if (
      !response.ok || response.redirected ||
      !/^application\/json(?:\s*;|$)/i.test(
        response.headers.get("content-type") ?? "",
      ) ||
      Number(response.headers.get("content-length") ?? "0") > maxBytes
    ) throw Error("connector unavailable");
    const reader = response.body?.getReader();
    if (!reader) throw Error("empty connector");
    const chunks: Uint8Array[] = [];
    let length = 0;
    try {
      while (true) {
        const chunk = await withinAbortBudget(reader.read(), controller.signal);
        if (chunk.done) break;
        length += chunk.value.byteLength;
        if (length > maxBytes) throw Error("connector too large");
        chunks.push(chunk.value);
      }
    } finally {
      await reader.cancel();
      reader.releaseLock();
    }
    const bytes = new Uint8Array(length);
    let start = 0;
    for (const chunk of chunks) {
      bytes.set(chunk, start);
      start += chunk.byteLength;
    }
    return validateConnectorPayload(
      JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(bytes)),
      pharmacyId,
      config.source,
    );
  } finally {
    clearTimeout(timeout);
    if (response?.body && !response.body.locked) await response.body.cancel();
  }
}
