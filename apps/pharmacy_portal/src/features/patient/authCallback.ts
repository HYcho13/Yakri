// Hash routing and Supabase's token fragments share the URL. Keep the callback
// destination in the query string so Auth can consume its fragment unchanged.
export const WEB_AUTH_REDIRECT_URL =
  "https://yakri-demo.pages.dev/?auth_callback=1";
export const STAFF_AUTH_REDIRECT_URL =
  "https://yakri-demo.pages.dev/?auth_callback=staff";

export function isAuthCallback(search: string, hash: string): boolean {
  const query = new URLSearchParams(search);
  const fragment = new URLSearchParams(hash.replace(/^#/, ""));
  return (
    ["1", "staff"].includes(query.get("auth_callback") ?? "") ||
    query.has("code") ||
    fragment.has("access_token") ||
    fragment.has("error")
  );
}

export function authCallbackMessage(search: string, hash: string): string {
  const query = new URLSearchParams(search);
  const fragment = new URLSearchParams(hash.replace(/^#/, ""));
  const code = fragment.get("error_code") ?? query.get("error_code");
  if (code === "otp_expired") {
    return "인증 링크가 만료되었거나 이미 사용됐어요. 가입한 이메일을 입력하고 인증 메일을 다시 받아 주세요. 이미 인증했다면 로그인할 수 있어요.";
  }
  if (fragment.has("error") || query.has("error")) {
    return "이메일 인증을 완료하지 못했어요. 가입한 이메일로 인증 메일을 다시 받아 주세요.";
  }
  return "";
}
