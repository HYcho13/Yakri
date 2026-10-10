import { sharedSupabaseClient } from '../../services/supabaseClient';
import { setPatientView } from "./patientViewMode";
import {
  type SupabaseClient,
  type User,
} from "@supabase/supabase-js";
import {
  legalDocumentUrl,
  RemoteLegalDocumentRepository,
} from "./legalDocumentRepository";
import { WEB_AUTH_REDIRECT_URL } from "./authCallback";

export type PatientAccount = { id: string; email: string };
export type AccountMedicine = {
  id: string;
  displayName: string;
  strength: string | null;
  dosageForm: string | null;
};

export interface PatientAccountRepository {
  landingRole?(): Promise<"admin" | "pharmacist" | "user">;
  currentUser(): Promise<PatientAccount | null>;
  watchAuth(listener: (user: PatientAccount | null) => void): () => void;
  signIn(email: string, password: string): Promise<void>;
  signUp(
    email: string,
    password: string,
  ): Promise<"signed-in" | "verify-email">;
  resendConfirmation(email: string): Promise<void>;
  signOut(): Promise<void>;
  displayName(): Promise<string>;
  updateDisplayName(name: string): Promise<void>;
  acceptRequiredAgreements(): Promise<void>;
  hasRequiredAgreements(): Promise<boolean>;
  hasMedicationSyncConsent(): Promise<boolean>;
  enableMedicationSync(): Promise<void>;
  disableMedicationSync(): Promise<void>;
  listMedicines(): Promise<AccountMedicine[]>;
  replaceMedicines(medicines: AccountMedicine[]): Promise<void>;
  legalUrl(document: "terms" | "privacy"): string;
}

const CONSENT_VERSION = "2026-09-25-v1";

export function createConfiguredPatientAccountRepository(): PatientAccountRepository | null {
  const url = import.meta.env.VITE_SUPABASE_URL?.trim();
  const publishableKey = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
  if (
    !url?.startsWith("https://") ||
    !publishableKey?.startsWith("sb_publishable_")
  )
    return null;
  return new SupabasePatientAccountRepository(
    sharedSupabaseClient(url, publishableKey),
    url,
  );
}

function accountFrom(user: User | null): PatientAccount | null {
  return user ? { id: user.id, email: user.email ?? "" } : null;
}

export class SupabasePatientAccountRepository implements PatientAccountRepository {
  constructor(
    private readonly client: SupabaseClient,
    private readonly projectUrl: string,
  ) {}

  legalUrl(document: "terms" | "privacy") {
    return legalDocumentUrl(document);
  }

  private async requiredDocuments() {
    const repository = new RemoteLegalDocumentRepository(this.projectUrl);
    const [terms, privacy] = await Promise.all([
      repository.load("terms"),
      repository.load("privacy"),
    ]);
    return { terms, privacy };
  }

  private async requireUser() {
    const { data, error } = await this.client.auth.getUser();
    if (error || !data.user) throw new Error("로그인 후 이용해 주세요.");
    return data.user;
  }

  async landingRole(): Promise<"admin" | "pharmacist" | "user"> {
    const { data, error } = await this.client.rpc("get_staff_account_context");
    if (error) throw new Error("계정 역할을 확인하지 못했습니다.");
    return data?.can_admin === true
      ? "admin"
      : data?.can_respond === true
        ? "pharmacist"
        : "user";
  }

  async currentUser() {
    // Local session is for presentation only; requireUser still verifies every protected operation.
    const { data, error } = await this.client.auth.getSession();
    if (error) throw error;
    return accountFrom(data.session?.user ?? null);
  }

  watchAuth(listener: (user: PatientAccount | null) => void) {
    const { data } = this.client.auth.onAuthStateChange((_event, session) => {
      listener(accountFrom(session?.user ?? null));
    });
    return () => data.subscription.unsubscribe();
  }

  async signIn(email: string, password: string) {
    const { data, error } = await this.client.auth.signInWithPassword({
      email: email.trim(),
      password,
    });
    if (error) throw error;
    if (data.user) setPatientView(data.user.id, false);
  }

  async signUp(email: string, password: string) {
    const { data, error } = await this.client.auth.signUp({
      email: email.trim(),
      password,
      options: { emailRedirectTo: WEB_AUTH_REDIRECT_URL },
    });
    if (error) throw error;
    return data.session ? ("signed-in" as const) : ("verify-email" as const);
  }

  async signOut() {
    const { data } = await this.client.auth.getSession();
    const { error } = await this.client.auth.signOut();
    if (error) throw error;
    if (data.session?.user) setPatientView(data.session.user.id, false);
  }

  async resendConfirmation(email: string) {
    const { error } = await this.client.auth.resend({
      type: "signup",
      email: email.trim(),
      options: { emailRedirectTo: WEB_AUTH_REDIRECT_URL },
    });
    if (error) throw error;
  }

  async displayName() {
    const user = await this.requireUser();
    const { data, error } = await this.client
      .from("profiles")
      .select("display_name")
      .eq("id", user.id)
      .single();
    if (error) throw error;
    return String(data.display_name ?? "");
  }

  async updateDisplayName(name: string) {
    const user = await this.requireUser();
    const trimmed = name.trim();
    if (trimmed.length > 40)
      throw new Error("닉네임은 40자 이내로 입력해 주세요.");
    const { error } = await this.client
      .from("profiles")
      .update({ display_name: trimmed || null })
      .eq("id", user.id);
    if (error) throw error;
  }

  async acceptRequiredAgreements() {
    const user = await this.requireUser();
    const { terms, privacy } = await this.requiredDocuments();
    const { error } = await this.client.from("user_agreements").upsert(
      [
        {
          user_id: user.id,
          document_type: "service_terms",
          document_version: terms.version,
        },
        {
          user_id: user.id,
          document_type: "privacy_policy",
          document_version: privacy.version,
        },
      ],
      {
        onConflict: "user_id,document_type,document_version",
        ignoreDuplicates: true,
      },
    );
    if (error) throw error;
  }

  async hasRequiredAgreements() {
    const user = await this.requireUser();
    const { terms, privacy } = await this.requiredDocuments();
    const { data, error } = await this.client
      .from("user_agreements")
      .select("document_type, document_version, withdrawn_at")
      .eq("user_id", user.id)
      .is("withdrawn_at", null);
    if (error) throw error;
    return (
      data.some(
        (row) =>
          row.document_type === "service_terms" &&
          row.document_version === terms.version,
      ) &&
      data.some(
        (row) =>
          row.document_type === "privacy_policy" &&
          row.document_version === privacy.version,
      )
    );
  }

  async hasMedicationSyncConsent() {
    const user = await this.requireUser();
    const { data, error } = await this.client
      .from("medication_sync_consents")
      .select("user_id")
      .eq("user_id", user.id)
      .maybeSingle();
    if (error) throw error;
    return data != null;
  }

  async enableMedicationSync() {
    const user = await this.requireUser();
    const { error } = await this.client
      .from("medication_sync_consents")
      .insert({
        user_id: user.id,
        consent_version: CONSENT_VERSION,
      });
    if (error) throw error;
  }

  async disableMedicationSync() {
    const user = await this.requireUser();
    const { error } = await this.client
      .from("medication_sync_consents")
      .delete()
      .eq("user_id", user.id);
    if (error) throw error;
  }

  async listMedicines() {
    const user = await this.requireUser();
    const { data, error } = await this.client
      .from("saved_medicines")
      .select("id, display_name, strength, dosage_form")
      .eq("user_id", user.id)
      .order("created_at");
    if (error) throw error;
    return (data ?? []).map((row) => ({
      id: String(row.id),
      displayName: String(row.display_name),
      strength: row.strength as string | null,
      dosageForm: row.dosage_form as string | null,
    }));
  }

  async replaceMedicines(medicines: AccountMedicine[]) {
    await this.requireUser();
    if (medicines.length > 50)
      throw new Error("복용약은 50개까지 저장할 수 있어요.");
    const { error } = await this.client.rpc("replace_own_saved_medicines", {
      items: medicines.map((medicine) => ({
        id: medicine.id,
        display_name: medicine.displayName,
        strength: medicine.strength,
        dosage_form: medicine.dosageForm,
      })),
    });
    if (error) throw error;
  }
}
