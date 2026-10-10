import { expect, it } from "vitest";
import {
  authCallbackMessage,
  isAuthCallback,
  WEB_AUTH_REDIRECT_URL,
} from "./authCallback";

it("인증 주소는 운영 사이트이며 세션 토큰용 fragment를 사용하지 않는다", () => {
  const url = new URL(WEB_AUTH_REDIRECT_URL);
  expect(url.origin).toBe("https://yakri-demo.pages.dev");
  expect(url.hash).toBe("");
  expect(isAuthCallback(url.search, "")).toBe(true);
});
it("성공 토큰과 오류 fragment를 계정 화면 경로로 식별한다", () => {
  expect(isAuthCallback("", "#access_token=test&refresh_token=test")).toBe(
    true,
  );
  expect(
    isAuthCallback("", "#error=access_denied&error_code=otp_expired"),
  ).toBe(true);
  expect(isAuthCallback("", "#/pharmacy")).toBe(false);
});
it("서버 오류 원문을 반사하지 않고 만료 복구 방법을 알려준다", () => {
  const message = authCallbackMessage(
    "",
    "#error=access_denied&error_code=otp_expired&error_description=UNTRUSTED",
  );
  expect(message).toContain("만료");
  expect(message).toContain("다시 받아");
  expect(message).not.toContain("UNTRUSTED");
  expect(authCallbackMessage("", "#access_token=test")).toBe("");
});
