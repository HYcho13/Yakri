import { createPausedHandler } from "./paused.ts";

Deno.test("old clients and direct requests receive no medicine results", async () => {
  const handler = createPausedHandler();
  for (const path of ["", "?symptom=두통", "?symptom=unknown"]) {
    const response = handler(new Request(`https://example.test/${path}`));
    const body = await response.json();
    if (
      response.status !== 503 || body.code !== "feature_under_review" ||
      "items" in body || response.headers.get("Cache-Control") !== "no-store"
    ) {
      throw new Error("paused endpoint exposed results or an incorrect status");
    }
  }
});

Deno.test("paused endpoint preserves preflight and rejects mutations", () => {
  const handler = createPausedHandler();
  const preflight = handler(
    new Request("https://example.test", { method: "OPTIONS" }),
  );
  if (
    preflight.status !== 204 ||
    preflight.headers.get("Access-Control-Allow-Origin") !== "*"
  ) {
    throw new Error("preflight failed");
  }
  if (
    handler(new Request("https://example.test", { method: "POST" })).status !==
      405
  ) {
    throw new Error("mutation accepted");
  }
});
