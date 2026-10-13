import { sharedSupabaseClient } from "../../services/supabaseClient";
import type { SupabaseClient } from "@supabase/supabase-js";
export type EvidenceDocument = {
  type: string;
  title: string;
  version: string;
  body: string;
};
export type EvidenceReceipt = {
  id: string;
  user_id: string;
  method: string;
  received_at: string;
  signature_deleted_at: string | null;
  document_set_hash: string;
  account_email?: string | null;
  display_name?: string | null;
  legal_name?: string | null;
  account_type?: "admin" | "pharmacy" | "pharmacy_applicant" | "user";
  documents?: EvidenceDocument[];
  agreement_events?: {
    document_type: string;
    document_version: string;
    action: string;
    source: string;
    occurred_at: string;
  }[];
};
export interface EvidenceReviewRepository {
  list(reason: string): Promise<EvidenceReceipt[]>;
  read(
    id: string,
    reason: string,
  ): Promise<{ receipt: EvidenceReceipt; signature_base64: string | null }>;
  watchAuth(callback: () => void): () => void;
}
export function createEvidenceReviewRepository(): EvidenceReviewRepository | null {
  const url = import.meta.env.VITE_SUPABASE_URL?.trim(),
    key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
  return url && key
    ? new SupabaseEvidenceReviewRepository(sharedSupabaseClient(url, key))
    : null;
}
class SupabaseEvidenceReviewRepository implements EvidenceReviewRepository {
  constructor(private client: SupabaseClient) {}
  async request(body: Record<string, unknown>) {
    const {
      data: { session },
    } = await this.client.auth.getSession();
    if (!session) throw new Error("관리자 로그인이 필요합니다.");
    const { data, error } = await this.client.functions.invoke(
      "consent-evidence",
      { body, headers: { Authorization: `Bearer ${session.access_token}` } },
    );
    const {
      data: { session: current },
    } = await this.client.auth.getSession();
    if (error || current?.user.id !== session.user.id)
      throw new Error(
        "동의 증빙을 확인하지 못했어요. 관리자 권한과 연결을 확인해 주세요.",
      );
    return data;
  }
  async list(reason: string) {
    return (await this.request({ action: "admin_list", reason }))
      .receipts as EvidenceReceipt[];
  }
  async read(id: string, reason: string) {
    return await this.request({ action: "read", receipt_id: id, reason });
  }
  watchAuth(callback: () => void) {
    const { data } = this.client.auth.onAuthStateChange(() => callback());
    return () => data.subscription.unsubscribe();
  }
}
