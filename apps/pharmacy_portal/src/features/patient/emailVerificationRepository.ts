import { sharedSupabaseClient } from '../../services/supabaseClient';
import { type SupabaseClient } from "@supabase/supabase-js";

export type EmailVerificationState = "confirmed" | "unconfirmed" | "no-session";
export interface EmailVerificationRepository {
  verifyCurrentEmail(): Promise<EmailVerificationState>;
}

export function createEmailVerificationRepository(): EmailVerificationRepository | null {
  const url = import.meta.env.VITE_SUPABASE_URL?.trim();
  const key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
  return url?.startsWith("https://") && key?.startsWith("sb_publishable_")
    ? new SupabaseEmailVerificationRepository(sharedSupabaseClient(url, key))
    : null;
}

export class SupabaseEmailVerificationRepository
  implements EmailVerificationRepository
{
  constructor(private readonly client: SupabaseClient) {}
  async verifyCurrentEmail(): Promise<EmailVerificationState> {
    // Auth initializes the callback first. A URL flag or cached session alone
    // is not evidence that the email is verified: ask the Auth server.
    const { data, error } = await this.client.auth.getUser();
    if (error) {
      if (error.name === "AuthSessionMissingError") return "no-session";
      throw new Error("Email verification status unavailable");
    }
    if (!data.user) return "no-session";
    return data.user.email_confirmed_at ? "confirmed" : "unconfirmed";
  }
}
