import { createClient, FunctionsHttpError, type SupabaseClient } from '@supabase/supabase-js';

export interface AccountDeletionRepository {
  deleteAccount(email: string, password: string): Promise<void>;
}

export class AccountDeletionError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'AccountDeletionError';
  }
}

export function createAccountDeletionRepository(): AccountDeletionRepository | null {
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

export class SupabaseAccountDeletionRepository implements AccountDeletionRepository {
  constructor(private readonly client: SupabaseClient) {}

  async deleteAccount(email: string, password: string): Promise<void> {
    const { error: signInError } = await this.client.auth.signInWithPassword({ email, password });
    if (signInError) {
      throw new AccountDeletionError('이메일 또는 비밀번호를 확인해 주세요.');
    }

    const { error } = await this.client.functions.invoke('delete-account', {
      body: { password, confirmation: 'DELETE' },
    });
    if (!error) return;

    if (error instanceof FunctionsHttpError) {
      const body = await error.context.json().catch(() => null) as { message?: unknown } | null;
      if (typeof body?.message === 'string' && body.message.length > 0) {
        throw new AccountDeletionError(body.message);
      }
    }
    throw new AccountDeletionError('계정 삭제를 완료하지 못했어요. 잠시 후 다시 시도해 주세요.');
  }
}
