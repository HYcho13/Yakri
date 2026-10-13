import {
  decodePng,
  type EvidenceDependencies,
  evidenceManifest,
  handleEvidence,
  type Receipt,
  sha256,
} from "./handler.ts";
import { syntheticPng } from "./fixture.ts";
const owner = "11111111-1111-4111-8111-111111111111";
const session = "22222222-2222-4222-8222-222222222222";
const id = "33333333-3333-4333-8333-333333333333";
function assert(value: unknown, message = "Assertion failed"): asserts value {
  if (!value) throw new Error(message);
}
function context() {
  const calls: { name: string; args: Record<string, unknown> }[] = [];
  const uploads: string[] = [];
  const removes: string[] = [];
  let failSave = false;
  let read: Receipt | null = null;
  let replay: Receipt | null = null;
  let admin = false;
  const d: EvidenceDependencies = {
    authenticate: async (token) => {
      if (token !== "qa-token") throw new Error();
      return { id: owner, sessionId: session };
    },
    rpc: async (name, args) => {
      calls.push({ name, args });
      if (name === "consent_evidence_session") return true;
      if (
        name === "consent_evidence_list" ||
        name === "consent_evidence_admin_list"
      ) {
        if (name === "consent_evidence_admin_list" && !admin) {
          throw { code: "42501" };
        }
        return [];
      }
      if (name === "consent_evidence_read") return read;
      if (name === "consent_evidence_save") {
        if (failSave) throw new Error("private internal detail");
        return replay ?? {
          id,
          user_id: owner,
          method: args.signature_path ? "handwritten" : "consent_only",
          document_set_hash: args.document_hash,
          signature_path: args.signature_path,
          signature_sha256: args.signature_hash,
          received_at: "2026-10-12T00:00:00Z",
        };
      }
      return null;
    },
    upload: async (path) => {
      uploads.push(path);
    },
    remove: async (path) => {
      removes.push(path);
    },
    download: async () => decodePng(syntheticPng),
  };
  return {
    d,
    calls,
    uploads,
    removes,
    setFail: () => failSave = true,
    setRead: (r: Receipt | null) => read = r,
    setReplay: (r: Receipt) => replay = r,
    setAdmin: () => admin = true,
  };
}
function request(body: unknown, token = "qa-token") {
  return new Request("https://example.test/consent-evidence", {
    method: "POST",
    headers: {
      authorization: `Bearer ${token}`,
      "content-type": "application/json",
    },
    body: JSON.stringify(body),
  });
}
async function saveBody(storage = true) {
  return {
    action: "save",
    request_id: id,
    document_set_hash: (await evidenceManifest()).document_set_hash,
    accepted_terms: true,
    accepted_privacy: true,
    accepted_signature_storage: storage,
    ...(storage ? { signature_png_base64: syntheticPng } : {}),
  };
}
Deno.test("PNG checks dimensions, CRC, type and bounded size", () => {
  assert(decodePng(syntheticPng).length > 60);
  for (
    const bad of [
      "not png",
      "",
      syntheticPng.slice(0, -8),
      btoa("x".repeat(131073)),
    ]
  ) {
    let rejected = false;
    try {
      decodePng(bad);
    } catch {
      rejected = true;
    }
    assert(rejected);
  }
});
Deno.test("missing authentication, wrong method and oversized requests fail closed", async () => {
  const c = context();
  assert((await handleEvidence(request({}, "invalid"), c.d)).status === 401);
  assert(
    (await handleEvidence(
      new Request("https://example.test", { method: "GET" }),
      c.d,
    )).status === 405,
  );
  assert(
    (await handleEvidence(request({ padding: "x".repeat(200001) }), c.d))
      .status === 413,
  );
  assert(c.uploads.length === 0);
});
Deno.test("manifest binds three exact document snapshots including optional storage notice", async () => {
  const m = await evidenceManifest();
  assert(m.documents.length === 3);
  assert(
    m.document_set_hash === await sha256(new TextEncoder().encode(m.blob)),
  );
  assert(m.documents[2].body.includes("선택"));
  const r = await handleEvidence(request({ action: "manifest" }), context().d);
  assert(r.headers.get("cache-control") === "no-store");
});
Deno.test("explicit storage consent required and stale documents rejected without upload", async () => {
  const c = context();
  const b = await saveBody();
  assert(
    (await handleEvidence(
      request({ ...b, accepted_signature_storage: false }),
      c.d,
    )).status === 400,
  );
  assert(
    (await handleEvidence(request({ ...b, accepted_terms: false }), c.d))
      .status === 400,
  );
  assert(
    (await handleEvidence(
      request({ ...b, document_set_hash: "a".repeat(64) }),
      c.d,
    )).status === 409,
  );
  assert(c.uploads.length === 0);
});
Deno.test("signed save fixes owner and timestamp to server, never exposes paths, supports consent-only", async () => {
  const c = context();
  const b = await saveBody();
  const result = await handleEvidence(
    request({
      ...b,
      owner_id: "attacker",
      received_at: "1999",
      signature_path: "attacker",
    }),
    c.d,
  );
  assert(result.status === 200);
  const data = await result.json();
  assert(data.receipt.user_id === owner);
  assert(!("signature_path" in data.receipt));
  assert(!("signature_sha256" in data.receipt));
  const call = c.calls.find((x) => x.name === "consent_evidence_save")!;
  assert(call.args.owner_id === owner && call.args.session_id === session);
  assert(c.uploads[0].startsWith(owner + "/"));
  const no = context();
  assert(
    (await handleEvidence(request(await saveBody(false)), no.d)).status === 200,
  );
  assert(no.uploads.length === 0);
});
Deno.test("DB failure removes uploaded object and redacts internal failure details", async () => {
  const c = context();
  c.setFail();
  const r = await handleEvidence(request(await saveBody()), c.d);
  assert(r.status === 503);
  assert(c.removes[0] === c.uploads[0]);
  assert(!(await r.text()).includes("internal detail"));
});
Deno.test("idempotent replay removes redundant upload and returns original receipt", async () => {
  const c = context();
  c.setReplay({
    id,
    user_id: owner,
    method: "handwritten",
    document_set_hash: "a".repeat(64),
    received_at: "2026-10-12",
    signature_path: owner + "/original.png",
  });
  assert((await handleEvidence(request(await saveBody()), c.d)).status === 200);
  assert(c.removes[0] === c.uploads[0]);
});
Deno.test("foreign read returns not found; normal users cannot list all receipts", async () => {
  const c = context();
  assert(
    (await handleEvidence(request({ action: "read", receipt_id: id }), c.d))
      .status === 404,
  );
  assert(
    (await handleEvidence(
      request({ action: "admin_list", reason: "QA list review" }),
      c.d,
    )).status ===
      403,
  );
  assert(
    (await handleEvidence(request({ action: "admin_list" }), c.d)).status ===
      400,
  );
});
Deno.test("administrator list requires a reason and calls the audited RPC", async () => {
  const c = context();
  c.setAdmin();
  assert(
    (await handleEvidence(
      request({ action: "admin_list", reason: "  QA list review  " }),
      c.d,
    )).status === 200,
  );
  assert(
    c.calls.some((call) =>
      call.name === "consent_evidence_admin_list" &&
      call.args.reason === "QA list review"
    ),
  );
});
Deno.test("read verifies content hash and deletion uses owner-only DB authorization", async () => {
  const c = context();
  const hash = await sha256(decodePng(syntheticPng));
  c.setRead({
    id,
    user_id: owner,
    method: "handwritten",
    document_set_hash: "a".repeat(64),
    received_at: "2026-10-12",
    signature_path: owner + "/original.png",
    signature_sha256: hash,
  });
  const r = await handleEvidence(
    request({ action: "read", receipt_id: id }),
    c.d,
  );
  assert(r.status === 200);
  assert((await r.json()).signature_base64 === syntheticPng);
  assert(
    (await handleEvidence(
      request({ action: "delete_signature", receipt_id: id }),
      c.d,
    )).status === 200,
  );
  assert(
    c.calls.some((x) =>
      x.name === "consent_evidence_read" && x.args.for_delete === true
    ),
  );
  assert(c.removes.includes(owner + "/original.png"));
  c.setRead({
    id,
    user_id: owner,
    method: "handwritten",
    document_set_hash: "a".repeat(64),
    received_at: "2026-10-12",
    signature_path: owner + "/original.png",
    signature_sha256: "a".repeat(64),
  });
  assert(
    (await handleEvidence(request({ action: "read", receipt_id: id }), c.d))
      .status === 503,
  );
});
