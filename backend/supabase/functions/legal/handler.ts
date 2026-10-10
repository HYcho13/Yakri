import { privacy, terms } from "./documents.ts";

const baseStyle = `
  :root{color-scheme:light;font-family:-apple-system,BlinkMacSystemFont,"Noto Sans KR",sans-serif;color:#07152a;background:#f7f9fc}
  body{margin:0}.wrap{max-width:760px;margin:0 auto;padding:40px 22px 72px}nav{display:flex;gap:16px;flex-wrap:wrap;margin-bottom:32px}
  a{color:#087f6f;font-weight:700}h1{font-size:32px;line-height:1.25}h2{margin-top:32px;font-size:20px}p,li{line-height:1.75;color:#34445b}
  .notice{padding:16px;border-radius:14px;background:#eaf9f4;color:#125a46}.meta{color:#66758a;font-size:14px}
`;

function plainText(value: string): string {
  return value.replace(/<[^>]*>/g, "").replace(/&amp;/g, "&")
    .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').trim();
}

export function documentData(content: string) {
  const title = plainText(content.match(/<h1>(.*?)<\/h1>/s)![1]);
  const effectiveDate = content.match(/시행일 ([0-9-]+)/)![1];
  const version = content.match(/버전 ([0-9-]+)/)![1];
  const notice = plainText(content.match(/<p class="notice">(.*?)<\/p>/s)![1]);
  const sections = [...content.matchAll(/<h2>(.*?)<\/h2>(.*?)(?=<h2>|$)/gs)]
    .map((match) => ({
      heading: plainText(match[1]),
      paragraphs: [...match[2].matchAll(/<p>(.*?)<\/p>/gs)].map((entry) =>
        plainText(entry[1])
      ),
      items: [...match[2].matchAll(/<li>(.*?)<\/li>/gs)].map((entry) =>
        plainText(entry[1])
      ),
    }));
  return { title, effectiveDate, version, notice, sections };
}

const corsHeaders = {
  "access-control-allow-origin": "*",
  "access-control-allow-methods": "GET, OPTIONS",
  "access-control-allow-headers": "content-type",
};

function page(title: string, content: string): Response {
  const html =
    `<!doctype html><html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${title}</title><style>${baseStyle}</style></head><body><main class="wrap"><nav><a href="./terms">서비스 이용약관</a><a href="./privacy">개인정보 처리방침</a></nav>${content}</main></body></html>`;
  return new Response(html, {
    headers: {
      "content-type": "text/html; charset=utf-8",
      "cache-control": "public, max-age=300",
      "x-content-type-options": "nosniff",
      "content-security-policy":
        "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; frame-ancestors 'none'",
    },
  });
}

export function handleLegalRequest(request: Request): Response {
  if (request.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: corsHeaders });
  }
  if (request.method !== "GET" && request.method !== "HEAD") {
    return new Response("Method Not Allowed", {
      status: 405,
      headers: corsHeaders,
    });
  }
  const url = new URL(request.url);
  const name = url.pathname.split("/").filter(Boolean).at(-1);
  const content = name === "terms"
    ? terms
    : name === "privacy"
    ? privacy
    : null;
  if (!content) {
    return new Response("Not Found", { status: 404, headers: corsHeaders });
  }
  if (url.searchParams.get("format") === "json") {
    return new Response(
      request.method === "HEAD" ? null : JSON.stringify(documentData(content)),
      {
        headers: {
          ...corsHeaders,
          "content-type": "application/json; charset=utf-8",
          "cache-control": "no-store",
          "x-content-type-options": "nosniff",
        },
      },
    );
  }
  return page(
    name === "terms" ? "YakRi 서비스 이용약관" : "YakRi 개인정보 처리방침",
    content,
  );
}
