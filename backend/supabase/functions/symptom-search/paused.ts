// Product exposure is paused until the legal review is resolved. This entrypoint
// never loads the upstream key or calls the retained search implementation.
export function createPausedHandler() {
  const headers = {
    "Content-Type": "application/json; charset=utf-8",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers":
      "authorization, apikey, x-client-info, content-type",
    "Access-Control-Allow-Methods": "GET, OPTIONS",
    "Cache-Control": "no-store",
  };
  return (request: Request): Response => {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers });
    }
    const allowed = request.method === "GET";
    return new Response(
      JSON.stringify({
        code: allowed ? "feature_under_review" : "method_not_allowed",
      }),
      { status: allowed ? 503 : 405, headers },
    );
  };
}
