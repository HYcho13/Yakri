import { sharedSupabaseClient } from '../../services/supabaseClient';
import { setPatientView } from "../patient/patientViewMode";
import { type SupabaseClient } from "@supabase/supabase-js";
export interface ReviewApplication {
  id: string;
  pharmacy_name: string;
  address: string;
  status: "pending" | "approved" | "rejected" | "withdrawn";
  credential_last4: string;
  business_last4: string | null;
  business_verified_at: string | null;
  created_at: string;
  reviewed_at: string | null;
  review_version: number;
  review_note: string | null;
  evidence_complete: boolean;
}
export interface ReviewProof {
  applicant_name: string | null;
  license_number: string;
  account_email?:string;contact_phone?:string;birth_date?:string|null;business_number?:string;
  licenseUrl: string | null;
  affiliationUrl: string | null;
}
export interface ReviewDecision {
  decision: "approve" | "reject" | "revoke";
  note: string;
  license: boolean;
  identity: boolean;
  affiliation: boolean;
}
export interface AdminReviewRepository {
  switchToPatient?(): Promise<void>;
  email(): Promise<string | null>;
  watchAuth(listener: () => void): () => void;
  signIn(email: string, password: string): Promise<void>;
  signOut(): Promise<void>;
  allowed(): Promise<boolean>;
  list(): Promise<ReviewApplication[]>;
  proof(id: string): Promise<ReviewProof>;
  review(row: ReviewApplication, decision: ReviewDecision): Promise<void>;
}
export class AdminAccessError extends Error {
  constructor() {
    super("관리자 권한이 없거나 변경됐습니다. 다시 로그인해 주세요.");
  }
}
export function createAdminReviewRepository(): AdminReviewRepository | null {
  const url = import.meta.env.VITE_SUPABASE_URL?.trim(),
    key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
  return url && key
    ? new SupabaseAdminReviewRepository(sharedSupabaseClient(url, key))
    : null;
}
export class SupabaseAdminReviewRepository implements AdminReviewRepository {
  constructor(private client: SupabaseClient) {}
  async switchToPatient() {
    if (!(await this.allowed())) throw new AdminAccessError();
    const { data, error } = await this.client.auth.getUser();
    if (error || !data.user) throw new AdminAccessError();
    setPatientView(data.user.id, true);
  }
  async email() {
    const { data, error } = await this.client.auth.getUser();
    if (error && error.name !== "AuthSessionMissingError")
      throw new Error("로그인 상태를 확인하지 못했습니다.");
    return data.user?.email ?? null;
  }
  watchAuth(listener: () => void) {
    let userId: string | null | undefined;
    const { data } = this.client.auth.onAuthStateChange((event, session) => {
      const next = session?.user.id ?? null;
      if (event === 'INITIAL_SESSION') { userId = next; return; }
      const changed = userId !== next;
      userId = next;
      if (changed || event === 'SIGNED_OUT' || event === 'USER_UPDATED') listener();
    });
    return () => data.subscription.unsubscribe();
  }
  async signIn(email: string, password: string) {
    const { data, error } = await this.client.auth.signInWithPassword({
      email: email.trim(),
      password,
    });
    if (error) throw new Error("로그인 정보를 확인해 주세요.");
    if (data.user) setPatientView(data.user.id, false);
  }
  async signOut() {
    const { error } = await this.client.auth.signOut();
    if (error) throw new Error("로그아웃하지 못했습니다.");
  }
  private async rpc(name: string, params: Record<string, unknown> = {}) {
    const { data, error } = await this.client.rpc(name, params);
    if (error) {
      if (error.code === "42501") throw new AdminAccessError();
      throw new Error(
        error.code === "40001"
          ? "신청 상태가 변경됐습니다. 새로고침 후 다시 검토해 주세요."
          : "검토를 저장하지 못했습니다. 확인 항목과 연결을 점검해 주세요.",
      );
    }
    return data;
  }
  async allowed() {
    return (await this.rpc("is_review_admin")) === true;
  }
  async list() {
    return (await this.rpc("list_staff_reviews")) as ReviewApplication[];
  }
  async proof(id: string) {
    const data = await this.rpc("read_staff_review_proof", {
      target_request: id,
    });
    const sign = async (path: string | null) => {
      if (!path) return null;
      const { data, error } = await this.client.storage
        .from("staff-evidence")
        .createSignedUrl(path, 60);
      if (error)
        throw new Error("비공개 증빙을 열지 못했습니다. 다시 확인해 주세요.");
      return data.signedUrl;
    };
    return {
      applicant_name: data.applicant_name,
      account_email:data.account_email,contact_phone:data.contact_phone,birth_date:data.birth_date,business_number:data.business_number,
      license_number: data.license_number,
      licenseUrl: await sign(data.license_path),
      affiliationUrl: await sign(data.affiliation_path),
    };
  }
  async review(row: ReviewApplication, d: ReviewDecision) {
    await this.rpc("review_staff_application", {
      target_request: row.id,
      expected_version: row.review_version,
      decision: d.decision,
      review_note: d.note.trim(),
      license_verified: d.license,
      identity_verified: d.identity,
      affiliation_verified: d.affiliation,
    });
  }
}
