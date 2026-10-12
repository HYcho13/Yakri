import { handleLegalRequest } from "./handler.ts";

Deno.test("public legal JSON preserves Korean content, versions and section structure", async () => {
  for (
    const [name, title, version, sections] of [
      ["terms", "YakRi 서비스 이용약관", "2026-09-17", 6],
      ["privacy", "YakRi 개인정보 처리방침", "2026-09-25", 10],
    ] as const
  ) {
    const response = handleLegalRequest(
      new Request(`https://example.test/legal/${name}?format=json`),
    );
    const doc = await response.json();
    if (
      response.status !== 200 || doc.title !== title ||
      doc.version !== version || doc.sections.length !== sections
    ) throw new Error("Document mismatch");
    if (
      !response.headers.get("content-type")?.includes("application/json") ||
      response.headers.get("access-control-allow-origin") !== "*"
    ) throw new Error("Invalid JSON/CORS headers");
    if (
      JSON.stringify(doc).includes("<h1>") || JSON.stringify(doc).includes("�")
    ) throw new Error("Invalid plain text");
    if (
      !doc.sections.some((section: { items: string[] }) =>
        section.items.length > 0
      )
    ) throw new Error("Missing list items");
  }
});

Deno.test("legal API handles preflight, unknown documents and invalid methods", () => {
  const status = (path: string, method = "GET") =>
    handleLegalRequest(
      new Request(`https://example.test/legal/${path}`, { method }),
    ).status;
  if (
    status("terms", "OPTIONS") !== 204 ||
    status("unknown?format=json") !== 404 || status("terms", "POST") !== 405
  ) throw new Error("Invalid response");
});
