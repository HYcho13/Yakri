import { privacy, terms } from "../legal/documents.ts";
import { corsHeaders } from "npm:@supabase/supabase-js@2.116.0/cors";
export type Receipt = {
  id: string;
  user_id: string;
  document_set_hash: string;
  method: string;
  received_at: string;
  signature_path?: string | null;
  signature_sha256?: string | null;
  signature_deleted_at?: string | null;
  documents?: unknown;
};
export type EvidenceDependencies = {
  authenticate(token: string): Promise<{ id: string; sessionId: string }>;
  rpc(name: string, args: Record<string, unknown>): Promise<unknown>;
  upload(path: string, png: Uint8Array): Promise<void>;
  download(path: string): Promise<Uint8Array>;
  remove(path: string): Promise<void>;
};
const uuid = /^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/i;
const hashPattern = /^[a-f0-9]{64}$/;
export const storageNotice =
  "서명 원본 보관은 선택입니다. 동의하면 본인이 그린 PNG 서명, 계정 식별자, 동의 문서 원문·버전·해시, 서버 접수 시각을 동의 의사 확인 및 동의 내역 열람·분쟁 대응 참고 목적으로 Supabase 비공개 저장소와 DB에 보관합니다. 계정 유지 중 보관하며 원본 보관 철회/원본 삭제 요청 시 서명 이미지를 삭제합니다. 계정 삭제 시 연결 동의 기록과 서명도 삭제합니다. 본인과 사유를 남긴 지정 관리자만 확인하며 약국에는 제공하지 않습니다. 원본 보관을 거부해도 서명 없는 동의 이력으로 이용할 수 있습니다. 필압·속도·위치·IP는 수집하지 않습니다. 이 기능은 법적 본인 인증이나 분쟁 결과를 보장하지 않습니다.";
export async function sha256(bytes: Uint8Array) {
  return [
    ...new Uint8Array(
      await crypto.subtle.digest("SHA-256", new Uint8Array(bytes).buffer),
    ),
  ].map(
    (b) => b.toString(16).padStart(2, "0"),
  ).join("");
}
function plain(html: string) {
  return html.replace(/<\/(h[12]|p|li)>/g, "\n").replace(/<[^>]+>/g, "")
    .replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(
      /&quot;/g,
      '"',
    ).trim();
}
export async function evidenceManifest() {
  const documents = [
    {
      type: "service_terms",
      version: "2026-09-17",
      title: "서비스 이용약관",
      body: plain(terms),
    },
    {
      type: "privacy_policy",
      version: "2026-09-25",
      title: "개인정보 처리방침",
      body: plain(privacy),
    },
    {
      type: "signature_storage_notice",
      version: "2026-10-12-v1",
      title: "선택적 서명 원본 보관 안내",
      body: storageNotice,
    },
  ];
  const blob = JSON.stringify(documents);
  return {
    documents,
    document_set_hash: await sha256(new TextEncoder().encode(blob)),
    blob,
  };
}
export function decodePng(encoded: unknown): Uint8Array {
  if (
    typeof encoded !== "string" || encoded.length > 180000 || !encoded.length ||
    !/^[A-Za-z0-9+/]*={0,2}$/.test(encoded)
  ) throw new Error("invalid_png");
  let raw: string;
  try {
    raw = atob(encoded);
  } catch {
    throw new Error("invalid_png");
  }
  const png = Uint8Array.from(raw, (c) => c.charCodeAt(0));
  if (
    png.length < 60 || png.length > 131072 ||
    [137, 80, 78, 71, 13, 10, 26, 10].some((v, i) => png[i] !== v)
  ) throw new Error("invalid_png");
  const view = new DataView(png.buffer);
  let offset = 8;
  let data = false;
  let ended = false;
  while (offset + 12 <= png.length) {
    const length = view.getUint32(offset);
    if (length > 131072 || offset + length + 12 > png.length) {
      throw new Error("invalid_png");
    }
    const kind = String.fromCharCode(...png.slice(offset + 4, offset + 8));
    if (offset === 8) {
      if (
        kind !== "IHDR" || length !== 13 ||
        view.getUint32(offset + 8) !== 640 ||
        view.getUint32(offset + 12) !== 240
      ) throw new Error("invalid_png");
    }
    if (kind === "IDAT") data = true;
    if (kind === "IEND") {
      if (length !== 0 || offset + 12 !== png.length) {
        throw new Error("invalid_png");
      }
      ended = true;
    }
    // Check every chunk CRC; reject arbitrary file bytes with a PNG prefix.
    let crc = 0xffffffff;
    for (const byte of png.slice(offset + 4, offset + 8 + length)) {
      crc ^= byte;
      for (let bit = 0; bit < 8; bit++) {
        crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0);
      }
    }
    if (((crc ^ 0xffffffff) >>> 0) !== view.getUint32(offset + 8 + length)) {
      throw new Error("invalid_png");
    }
    offset += length + 12;
  }
  if (!data || !ended || offset !== png.length) throw new Error("invalid_png");
  return png;
}
function publicReceipt(r: Receipt) {
  const { signature_path: _, signature_sha256: __, ...safe } = r;
  return safe;
}
function json(status: number, body: unknown) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      "content-type": "application/json",
      "cache-control": "no-store",
      "x-content-type-options": "nosniff",
    },
  });
}
async function readBody(request: Request): Promise<Record<string, unknown>> {
  if (!request.headers.get("content-type")?.startsWith("application/json")) {
    throw new Error("invalid_request");
  }
  const reader = request.body?.getReader();
  if (!reader) throw new Error("invalid_request");
  const chunks: Uint8Array[] = [];
  let total = 0;
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    total += value.length;
    if (total > 200000) {
      await reader.cancel();
      throw new Error("request_too_large");
    }
    chunks.push(value);
  }
  const bytes = new Uint8Array(total);
  let offset = 0;
  for (const c of chunks) {
    bytes.set(c, offset);
    offset += c.length;
  }
  const body = JSON.parse(new TextDecoder().decode(bytes));
  if (!body || Array.isArray(body) || typeof body !== "object") {
    throw new Error("invalid_request");
  }
  return body;
}
export async function handleEvidence(
  request: Request,
  d: EvidenceDependencies,
): Promise<Response> {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return json(405, { code: "method_not_allowed" });
  }
  let identity: { id: string; sessionId: string };
  try {
    const token = /^Bearer\s+(.+)$/i.exec(
      request.headers.get("authorization") ?? "",
    )?.[1];
    if (!token) throw new Error();
    identity = await d.authenticate(token);
    await d.rpc("consent_evidence_session", {
      owner_id: identity.id,
      session_id: identity.sessionId,
    });
  } catch {
    return json(401, { code: "authentication_required" });
  }
  let body: Record<string, unknown>;
  try {
    body = await readBody(request);
  } catch (e) {
    return json(
      e instanceof Error && e.message === "request_too_large" ? 413 : 400,
      { code: "invalid_request" },
    );
  }
  const own = { owner_id: identity.id, session_id: identity.sessionId };
  let uploaded: string | undefined;
  try {
    if (body.action === "manifest") {
      const { blob: _, ...manifest } = await evidenceManifest();
      return json(200, manifest);
    }
    if (body.action === "list" || body.action === "admin_list") {
      if (
        body.action === "admin_list" &&
        (typeof body.reason !== "string" || body.reason.trim().length < 5 ||
          body.reason.length > 200)
      ) {
        return json(400, { code: "review_reason_required" });
      }
      return json(200, {
        receipts: await d.rpc(
          body.action === "admin_list"
            ? "consent_evidence_admin_list"
            : "consent_evidence_list",
          {
            ...own,
            ...(body.action === "admin_list"
              ? { reason: (body.reason as string).trim() }
              : { as_admin: false }),
          },
        ),
      });
    }
    if (body.action === "save") {
      if (
        typeof body.request_id !== "string" || !uuid.test(body.request_id) ||
        body.accepted_terms !== true || body.accepted_privacy !== true ||
        typeof body.document_set_hash !== "string" ||
        !hashPattern.test(body.document_set_hash)
      ) return json(400, { code: "explicit_consent_required" });
      const manifest = await evidenceManifest();
      if (body.document_set_hash !== manifest.document_set_hash) {
        return json(409, { code: "document_changed" });
      }
      let imageHash: string | null = null;
      if (body.accepted_signature_storage === true) {
        const bytes = decodePng(body.signature_png_base64);
        imageHash = await sha256(bytes);
        uploaded = `${identity.id}/${crypto.randomUUID()}.png`;
        await d.upload(uploaded, bytes);
      } else if (body.signature_png_base64 != null) {
        return json(400, { code: "signature_storage_consent_required" });
      }
      const receipt = await d.rpc("consent_evidence_save", {
        ...own,
        request_id: body.request_id,
        document_blob: manifest.blob,
        document_hash: manifest.document_set_hash,
        signature_path: uploaded ?? null,
        signature_hash: imageHash,
      }) as Receipt;
      if (uploaded && receipt.signature_path !== uploaded) {
        await d.remove(uploaded);
      }
      uploaded = undefined;
      return json(200, { receipt: publicReceipt(receipt) });
    }
    if (body.action === "read" || body.action === "delete_signature") {
      if (typeof body.receipt_id !== "string" || !uuid.test(body.receipt_id)) {
        return json(400, { code: "invalid_request" });
      }
      const receipt = await d.rpc("consent_evidence_read", {
        viewer_id: identity.id,
        session_id: identity.sessionId,
        receipt_id: body.receipt_id,
        reason: typeof body.reason === "string" ? body.reason : null,
        for_delete: body.action === "delete_signature",
      }) as Receipt | null;
      if (!receipt) return json(404, { code: "not_found" });
      if (body.action === "delete_signature") {
        if (receipt.signature_path && !receipt.signature_deleted_at) {
          await d.remove(receipt.signature_path);
        }
        await d.rpc("consent_evidence_signature_deleted", {
          ...own,
          receipt_id: receipt.id,
        });
        return json(200, { deleted: true });
      }
      let signature: string | null = null;
      if (receipt.signature_path && !receipt.signature_deleted_at) {
        const bytes = await d.download(receipt.signature_path);
        if (await sha256(bytes) !== receipt.signature_sha256) {
          throw new Error("integrity_check_failed");
        }
        let binary = "";
        for (let offset = 0; offset < bytes.length; offset += 8192) {
          binary += String.fromCharCode(
            ...bytes.subarray(offset, offset + 8192),
          );
        }
        signature = btoa(binary);
      }
      return json(200, {
        receipt: publicReceipt(receipt),
        signature_base64: signature,
      });
    }
    return json(400, { code: "invalid_action" });
  } catch (error) {
    if (uploaded) {
      try {
        await d.remove(uploaded);
      } catch {
        /* Do not expose paths or contents; account deletion also sweeps owner files. */
      }
    }
    const code = typeof error === "object" && error !== null && "code" in error
      ? String(error.code)
      : "";
    if (error instanceof Error && error.message === "invalid_png") {
      return json(400, { code: "invalid_png" });
    }
    if (code === "28000") return json(401, { code: "authentication_required" });
    if (code === "42501") return json(403, { code: "administrator_required" });
    if (code === "23505") return json(409, { code: "idempotency_mismatch" });
    if (code === "54000") return json(429, { code: "receipt_limit" });
    if (code === "22023") return json(400, { code: "invalid_request" });
    return json(503, { code: "evidence_unavailable" });
  }
}
