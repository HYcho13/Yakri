import { sharedSupabaseClient } from '../../services/supabaseClient';
import { type SupabaseClient } from "@supabase/supabase-js";
import type { DemoInquiry } from "../demo/demoRepository";
import { SupabasePatientAccountRepository } from "../patient/patientAccountRepository";
import { STAFF_AUTH_REDIRECT_URL } from "../patient/authCallback";
import { legalDocumentUrl } from "../patient/legalDocumentRepository";
export interface StaffRegistration {
  pharmacy_name: string;
  address: string;
  credential_kind: "pharmacist_license" | "pharmacy_registration";
  credential_last4: string;
  status: "pending" | "approved" | "rejected" | "withdrawn";
  created_at: string;
  evidence_complete?: boolean;
  review_note?: string;
}
export interface StaffRegistrationDraft {
  pharmacyName: string;
  address: string;
  credentialKind: StaffRegistration["credential_kind"];
  credentialNumber: string;
  consent: boolean;
  applicantName?: string;
  contactPhone?:string;
  birthDate?:string;
  birthConsent?:boolean;
  licenseObject?: string;
  affiliationObject?: string;
}
export type ResponseStatus = "available" | "consultation_possible" | "unavailable" | "checking";
export class StaffWorkspaceAccessError extends Error {
  constructor() {
    super("담당자 업무 권한을 다시 확인해 주세요.");
  }
}
export interface StaffPharmacy {
  pharmacy_id: string;
  display_name: string;
  pending_count: number;
}
export interface StaffWorkspaceRepository {
  verifyBusiness?(body: Record<string, unknown>): Promise<string>;
  uploadEvidence?(file: File, kind: "license" | "affiliation"): Promise<string>;
  accountRole?(): Promise<string>;
  email(): Promise<string | null>;
  watchAuth(listener: (email: string | null) => void): () => void;
  signIn(email: string, password: string): Promise<void>;
  signUp(
    email: string,
    password: string,
  ): Promise<"signed-in" | "verify-email">;
  resendConfirmation(email: string): Promise<void>;
  registration(): Promise<StaffRegistration | null>;
  submitRegistration(draft: StaffRegistrationDraft): Promise<void>;
  hasRequiredAgreements(): Promise<boolean>;
  acceptRequiredAgreements(): Promise<void>;
  legalUrl(document: "terms" | "privacy"): string;
  signOut(): Promise<void>;
  allowed(): Promise<boolean>;
  pharmacies(): Promise<StaffPharmacy[]>;
  inquiries(pharmacyId: string): Promise<DemoInquiry[]>;
  receive(id: string): Promise<void>;
  respond(id: string, statuses: ResponseStatus[]): Promise<void>;
}
export function createStaffWorkspaceRepository(): StaffWorkspaceRepository | null {
  const url = import.meta.env.VITE_SUPABASE_URL?.trim(),
    key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
  return url && key
    ? new SupabaseStaffWorkspaceRepository(sharedSupabaseClient(url, key), url)
    : null;
}
export class SupabaseStaffWorkspaceRepository implements StaffWorkspaceRepository {
  constructor(
    private readonly client: SupabaseClient,
    private readonly projectUrl: string,
  ) {}
  legalUrl(document: "terms" | "privacy") {
    return legalDocumentUrl(document);
  }
  hasRequiredAgreements() {
    return new SupabasePatientAccountRepository(
      this.client,
      this.projectUrl,
    ).hasRequiredAgreements();
  }
  acceptRequiredAgreements() {
    return new SupabasePatientAccountRepository(
      this.client,
      this.projectUrl,
    ).acceptRequiredAgreements();
  }
  async signUp(email: string, password: string) {
    const { data, error } = await this.client.auth.signUp({
      email: email.trim(),
      password,
      options: { emailRedirectTo: STAFF_AUTH_REDIRECT_URL },
    });
    if (error)
      throw new Error("가입하지 못했어요. 이메일과 비밀번호를 확인해 주세요.");
    return data.session ? ("signed-in" as const) : ("verify-email" as const);
  }
  async resendConfirmation(email: string) {
    const { error } = await this.client.auth.resend({
      type: "signup",
      email: email.trim(),
      options: { emailRedirectTo: STAFF_AUTH_REDIRECT_URL },
    });
    if (error)
      throw new Error(
        "인증 메일을 보내지 못했어요. 잠시 후 다시 시도해 주세요.",
      );
  }
  async accountRole() {
    return (await this.rpc("get_staff_account_context")).account_role ?? "user";
  }
  async registration(): Promise<StaffRegistration | null> {
    return (await this.rpc("get_staff_account_context")).registration ?? null;
  }
  async submitRegistration(draft: StaffRegistrationDraft) {
    if (!draft.consent) throw new Error("증빙 수집·검토에 동의해 주세요.");
    if (
      draft.credentialKind !== "pharmacist_license" ||
      !draft.applicantName ||
      !draft.licenseObject ||
      !draft.affiliationObject
    )
      throw new Error("면허와 소속 증빙을 제출해 주세요.");
    if(!/^0[0-9]{8,10}$/.test(draft.contactPhone??'')) throw new Error('연락처를 확인해 주세요.');
    if(draft.birthDate&&!draft.birthConsent) throw new Error('생년월일 제공 동의를 확인해 주세요.');
    await this.rpc("submit_pharmacist_application_v2", {
      pharmacy_name: draft.pharmacyName.trim(),
      pharmacy_address: draft.address.trim(),
      applicant_name: draft.applicantName.trim(),
      contact_phone:draft.contactPhone,
      birth_date:draft.birthDate||null,
      accepted_birth_consent:draft.birthConsent===true,
      license_number: draft.credentialNumber.trim(),
      license_object: draft.licenseObject,
      affiliation_object: draft.affiliationObject,
      accepted_collection_consent: draft.consent,
    });
  }
  async verifyBusiness(body: Record<string, unknown>) {
    const { data, error } = await this.client.functions.invoke(
      "verify-staff-business",
      { body },
    );
    if (error || data?.verified !== true || typeof data.expires_at !== "string")
      throw new Error(
        "공식 사업자 정보와 일치하지 않거나 조회에 실패했습니다. 입력 정보와 연결을 확인해 주세요.",
      );
    return data.expires_at as string;
  }
  async uploadEvidence(file: File, kind: "license" | "affiliation") {
    const { data, error } = await this.client.auth.getUser();
    if (error || !data.user) throw new Error("로그인 후 첨부해 주세요.");
    const formats: Record<string, string> = {
      "image/jpeg": "jpg",
      "image/png": "png",
      "application/pdf": "pdf",
    };
    const ext = formats[file.type];
    if (!ext || file.size > 5242880 || file.size === 0)
      throw new Error("각 5MB 이하 JPG, PNG 또는 PDF를 선택해 주세요.");
    const path = `${data.user.id}/${crypto.randomUUID()}-${kind}.${ext}`;
    const result = await this.client.storage
      .from("staff-evidence")
      .upload(path, file, { contentType: file.type, upsert: false });
    if (result.error)
      throw new Error(
        "증빙을 첨부하지 못했습니다. 파일 형식과 연결을 확인해 주세요.",
      );
    return path;
  }
  private async rpc(name: string, params: Record<string, unknown> = {}) {
    const { data, error } = await this.client.rpc(name, params);
    if (
      error?.code === "42501" &&
      /operator_approval_required|pharmacy_access_required|active_profile_required|permission denied/.test(
        error.message,
      )
    ) {
      throw new StaffWorkspaceAccessError();
    }
    if (error)
      throw new Error(
        "요청을 처리하지 못했어요. 승인·문의 상태와 연결을 확인해 주세요.",
      );
    return data;
  }
  async email() {
    const { data, error } = await this.client.auth.getUser();
    if (error && error.name !== "AuthSessionMissingError")
      throw new Error("로그인 상태를 확인하지 못했어요.");
    return data.user?.email ?? null;
  }
  watchAuth(listener: (email: string | null) => void) {
    const { data } = this.client.auth.onAuthStateChange((event, session) => {
      // This callback only invalidates presentation. Server checks grant access.
      if (
        event === "SIGNED_OUT" ||
        event === "SIGNED_IN" ||
        event === "USER_UPDATED"
      ) {
        listener(session?.user.email ?? null);
      }
    });
    return () => data.subscription.unsubscribe();
  }
  async signIn(email: string, password: string) {
    const { error } = await this.client.auth.signInWithPassword({
      email,
      password,
    });
    if (error) throw new Error("로그인 정보를 확인해 주세요.");
  }
  async signOut() {
    const { error } = await this.client.auth.signOut();
    if (error) throw new Error("로그아웃하지 못했어요.");
  }
  async allowed() {
    return (await this.rpc("get_staff_account_context")).can_respond === true;
  }
  async pharmacies() {
    return (await this.rpc("list_demo_operator_pharmacies")) as StaffPharmacy[];
  }
  async inquiries(pharmacyId: string) {
    return (await this.rpc("list_demo_operator_inquiries", {
      selected_pharmacy_id: pharmacyId,
    })) as DemoInquiry[];
  }
  async receive(id: string) {
    await this.rpc("receive_demo_operator_inquiry", { target_inquiry_id: id });
  }
  async respond(id: string, statuses: ResponseStatus[]) {
    await this.rpc("respond_demo_inquiry", {
      target_inquiry_id: id,
      response_items: statuses.map((status, item_position) => ({
        item_position,
        status,
      })),
    });
  }
}
