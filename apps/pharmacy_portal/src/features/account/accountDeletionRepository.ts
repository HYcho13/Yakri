import { BrowserPendingProjectRequests } from "../patient/pendingProjectRequests";
import {
  createClient,
  FunctionsHttpError,
  type SupabaseClient,
} from "@supabase/supabase-js";

export interface AccountDeletionRepository {
  deleteAccount(email: string, password: string): Promise<void>;
}

export class AccountDeletionError extends Error {
  constructor(message: string, readonly serverDeleted = false) {
    super(message);
    this.name = "AccountDeletionError";
  }
}

export function createAccountDeletionRepository():
  | AccountDeletionRepository
  | null {
  const url = import.meta.env.VITE_SUPABASE_URL;
  const publishableKey = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY;
  if (!url || !publishableKey) return null;

  return new SupabaseAccountDeletionRepository(
    createClient(url, publishableKey, {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
        detectSessionInUrl: false,
      },
    }),
  );
}

export class SupabaseAccountDeletionRepository
  implements AccountDeletionRepository {
  constructor(
    private readonly client: SupabaseClient,
    private readonly clearPending: (owner: string) => Promise<void> = (owner) =>
      new BrowserPendingProjectRequests().removeAccount(owner),
  ) {}

  async deleteAccount(email: string, password: string): Promise<void> {
    const { data: signIn, error: signInError } = await this.client.auth
      .signInWithPassword({ email, password });
    if (signInError) {
      throw new AccountDeletionError("이메일 또는 비밀번호를 확인해 주세요.");
    }

    const owner = signIn.user?.id;
    if (!owner) {
      throw new AccountDeletionError(
        "로그인 계정을 확인하지 못했어요. 다시 시도해 주세요.",
      );
    }
    const { error } = await this.client.functions.invoke("delete-account", {
      body: { password, confirmation: "DELETE" },
    });
    if (!error) {
      try {
        await this.clearPending(owner);
      } catch {
        throw new AccountDeletionError(
          "서버 계정은 삭제됐지만 이 브라우저의 미확인 요청 정보를 지우지 못했어요. 브라우저 사이트 데이터를 확인해 주세요.",
          true,
        );
      }
      return;
    }

    if (error instanceof FunctionsHttpError) {
      const body = await error.context.json().catch(() => null) as {
        message?: unknown;
      } | null;
      if (typeof body?.message === "string" && body.message.length > 0) {
        throw new AccountDeletionError(body.message);
      }
    }
    throw new AccountDeletionError(
      "계정 삭제를 완료하지 못했어요. 잠시 후 다시 시도해 주세요.",
    );
  }
}
