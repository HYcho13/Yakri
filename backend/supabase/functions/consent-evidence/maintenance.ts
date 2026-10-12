export type MaintenanceDependencies = {
  authorize(token: string): Promise<boolean>;
  candidates(): Promise<string[]>;
  remove(path: string): Promise<void>;
};
export async function handleMaintenance(
  request: Request,
  token: string,
  d: MaintenanceDependencies,
) {
  const response = (status: number, body: unknown) =>
    new Response(JSON.stringify(body), {
      status,
      headers: {
        "content-type": "application/json",
        "cache-control": "no-store",
      },
    });
  if (request.method !== "POST") {
    return response(405, { code: "method_not_allowed" });
  }
  try {
    if (!await d.authorize(token)) {
      return response(401, { code: "authentication_required" });
    }
    const paths = await d.candidates();
    let removed = 0, failed = 0;
    for (const path of paths.slice(0, 100)) {
      if (!/^[a-f0-9-]{36}\/[a-f0-9-]{36}\.png$/.test(path)) {
        failed++;
        continue;
      }
      try {
        await d.remove(path);
        removed++;
      } catch {
        failed++;
      }
    }
    return response(failed ? 503 : 200, { removed, failed });
  } catch {
    return response(503, { code: "maintenance_unavailable" });
  }
}
