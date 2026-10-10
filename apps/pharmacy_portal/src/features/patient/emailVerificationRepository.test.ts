import { expect, it, vi } from "vitest";
import type { SupabaseClient } from "@supabase/supabase-js";
import { SupabaseEmailVerificationRepository } from "./emailVerificationRepository";

it("서버의 email_confirmed_at 확인 후에만 완료로 판단한다", async () => {
  const getUser = vi
    .fn()
    .mockResolvedValue({
      data: { user: { email_confirmed_at: null } },
      error: null,
    });
  const getSession = vi.fn();
  const repo = new SupabaseEmailVerificationRepository({
    auth: { getUser, getSession },
  } as unknown as SupabaseClient);
  expect(await repo.verifyCurrentEmail()).toBe("unconfirmed");
  getUser.mockResolvedValueOnce({
    data: { user: { email_confirmed_at: "2026-10-08T03:00:00Z" } },
    error: null,
  });
  expect(await repo.verifyCurrentEmail()).toBe("confirmed");
  expect(getSession).not.toHaveBeenCalled();
});
it("세션 없음과 서버 연결 실패를 성공으로 바꾸지 않는다", async () => {
  const getUser = vi
    .fn()
    .mockResolvedValue({
      data: { user: null },
      error: { name: "AuthSessionMissingError" },
    });
  const repo = new SupabaseEmailVerificationRepository({
    auth: { getUser },
  } as unknown as SupabaseClient);
  expect(await repo.verifyCurrentEmail()).toBe("no-session");
  getUser.mockResolvedValueOnce({
    data: { user: null },
    error: { name: "AuthRetryableFetchError" },
  });
  await expect(repo.verifyCurrentEmail()).rejects.toThrow("unavailable");
});
