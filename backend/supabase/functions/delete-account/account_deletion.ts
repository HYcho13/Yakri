import { corsHeaders } from "npm:@supabase/supabase-js@2.116.0/cors";

export type AccountDeletionDependencies = {
  getAuthenticatedUser: (
    accessToken: string,
  ) => Promise<{ id: string; email: string | null }>;
  verifyPassword: (email: string, password: string) => Promise<string>;
  cancelOpenInquiries: (userId: string) => Promise<void>;
  revokeSessions: (accessToken: string) => Promise<void>;
  deleteUser: (userId: string) => Promise<void>;
};

const json = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      "content-type": "application/json; charset=utf-8",
    },
  });

function bearerToken(request: Request): string | null {
  const authorization = request.headers.get("authorization") ?? "";
  const match = /^Bearer\s+(.+)$/i.exec(authorization);
  return match?.[1]?.trim() || null;
}

export async function handleAccountDeletion(
  request: Request,
  dependencies: AccountDeletionDependencies,
): Promise<Response> {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (request.method !== "POST") {
    return json(405, {
      code: "method_not_allowed",
      message: "POST 요청만 허용됩니다.",
    });
  }

  const accessToken = bearerToken(request);
  if (accessToken == null) {
    return json(401, {
      code: "authentication_required",
      message: "다시 로그인해 주세요.",
    });
  }

  let body: { password?: unknown; confirmation?: unknown };
  try {
    body = await request.json();
  } catch {
    return json(400, {
      code: "invalid_request",
      message: "요청 형식을 확인해 주세요.",
    });
  }

  if (
    body.confirmation !== "DELETE" || typeof body.password !== "string" ||
    body.password.length === 0
  ) {
    return json(400, {
      code: "confirmation_required",
      message: "비밀번호와 삭제 확인이 필요합니다.",
    });
  }

  let user: { id: string; email: string | null };
  try {
    user = await dependencies.getAuthenticatedUser(accessToken);
  } catch {
    return json(401, {
      code: "invalid_session",
      message: "세션이 만료됐어요. 다시 로그인해 주세요.",
    });
  }
  if (user.email == null || user.email.length === 0) {
    return json(409, {
      code: "email_unavailable",
      message: "비밀번호 확인이 가능한 이메일 계정이 아니에요.",
    });
  }

  try {
    const verifiedUserId = await dependencies.verifyPassword(
      user.email,
      body.password,
    );
    if (verifiedUserId !== user.id) {
      return json(403, {
        code: "identity_mismatch",
        message: "본인 확인 정보가 일치하지 않아요.",
      });
    }
  } catch {
    return json(403, {
      code: "invalid_credentials",
      message: "비밀번호를 확인해 주세요.",
    });
  }

  try {
    await dependencies.cancelOpenInquiries(user.id);
    await dependencies.revokeSessions(accessToken);
    await dependencies.deleteUser(user.id);
    return json(200, { deleted: true });
  } catch {
    return json(500, {
      code: "deletion_failed",
      message: "계정 삭제를 완료하지 못했어요. 잠시 후 다시 시도해 주세요.",
    });
  }
}
