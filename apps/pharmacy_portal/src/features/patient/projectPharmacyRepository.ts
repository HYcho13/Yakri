import {
  BrowserPendingProjectRequests,
  type PendingProjectRequests,
} from "./pendingProjectRequests";
import {
  sharedSupabaseClient,
  withDeadline,
} from "../../services/supabaseClient";
import { type SupabaseClient } from "@supabase/supabase-js";
import type { DemoInquiry } from "../demo/demoRepository";
import { cancelDemoInquiry } from "../demo/demoRepository";
import type { MedicineResult } from "./patientRepository";
export type ProjectPharmacy = { pharmacy_id: string; display_name: string };
export type ProjectClaim = {
  id: string;
  pharmacy_name: string;
  pharmacy_id: string | null;
  address?: string;
  note?: string | null;
  project_status?: string;
  proof_complete?: boolean;
  claim_status?: string;
  review_note?: string | null;
  review_version?: number;
};
export type ProjectClaimProof = {
  applicant_name: string;
  account_email: string;
  contact_phone: string;
  business_number: string;
  license_number: string;
  birth_date: string | null;
  licenseUrl: string | null;
  affiliationUrl: string | null;
};
export interface ProjectPharmacyRepository {
  readProof?(id: string): Promise<ProjectClaimProof>;
  list(): Promise<ProjectPharmacy[]>;
  send(pharmacyId: string, medicine: MedicineResult): Promise<DemoInquiry>;
  acknowledge?(id: string, expectedOwner: string | null): Promise<void>;
  watchIdentity?(listener: (id: string | null) => void): () => void;
  clearUnresolved?(expectedOwner: string | null): Promise<void>;
  fetch(id: string): Promise<DemoInquiry>;
  cancel(id: string): Promise<DemoInquiry>;
  claims(): Promise<ProjectClaim[]>;
  connect(claimId: string, version?: number): Promise<void>;
  reject?(claimId: string, version: number, note: string): Promise<void>;
}
export function createProjectPharmacyRepository():
  | ProjectPharmacyRepository
  | null {
  const url = import.meta.env.VITE_SUPABASE_URL?.trim();
  const key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
  return url && key
    ? new SupabaseProjectPharmacyRepository(sharedSupabaseClient(url, key))
    : null;
}
export class SupabaseProjectPharmacyRepository
  implements ProjectPharmacyRepository {
  constructor(
    private readonly client: SupabaseClient,
    private readonly pending: PendingProjectRequests =
      new BrowserPendingProjectRequests(),
  ) {}
  private async currentOwner(): Promise<string> {
    const { data, error } = await withDeadline(this.client.auth.getUser());
    if (error || !data.user?.id) {
      throw new Error("로그인 상태를 확인한 뒤 다시 시도해 주세요.");
    }
    return data.user.id;
  }
  watchIdentity(listener: (id: string | null) => void): () => void {
    const { data } = this.client.auth.onAuthStateChange((_event, session) =>
      listener(session?.user.id ?? null)
    );
    return () => data.subscription.unsubscribe();
  }
  async clearUnresolved(expectedOwner: string | null): Promise<void> {
    const owner = await this.currentOwner();
    if (!expectedOwner || owner !== expectedOwner) {
      throw new Error(
        "계정이 변경되어 요청을 정리하지 않았어요. 다시 확인해 주세요.",
      );
    }
    await this.pending.clearUnresolved(
      owner,
      async () => await this.currentOwner() === owner,
    );
  }
  async acknowledge(id: string, expectedOwner: string | null): Promise<void> {
    const owner = await this.currentOwner();
    if (!expectedOwner || owner !== expectedOwner) return;
    await this.pending.acknowledge(
      owner,
      id,
      async () => await this.currentOwner() === owner,
    );
  }
  async list(): Promise<ProjectPharmacy[]> {
    const { data, error } = await this.client.rpc("list_project_pharmacies");
    if (error) {
      throw new Error("연결된 약국을 불러오지 못했어요. 다시 확인해 주세요.");
    }
    return data ?? [];
  }
  async send(
    pharmacyId: string,
    medicine: MedicineResult,
  ): Promise<DemoInquiry> {
    const owner = await this.currentOwner();
    const items = [{
      displayName: medicine.displayName,
      productCode: medicine.productCode,
      ...(medicine.dosageForm ? { dosageForm: medicine.dosageForm } : {}),
      ...(medicine.strength ? { strength: medicine.strength } : {}),
    }];
    const payload = { selected_pharmacy_id: pharmacyId, medicine_items: items };
    const result = await this.pending.send(
      owner,
      payload,
      async ({ id, token }) => {
        const { data, error } = await withDeadline(
          Promise.resolve(this.client.rpc("create_project_inquiry_v2", {
            ...payload,
            request_id: id,
            request_token: token,
            expected_owner: owner,
          })),
        );
        if (error) {
          if (error.message.includes("pharmacy_intake_paused")) {
            throw new Error("이 약국은 문의 접수가 중지되어 있어요.");
          }
          if (error.message.includes("unverified_medicine")) {
            throw new Error("공식 기준정보에서 약품을 다시 선택해 주세요.");
          }
          if (error.message.includes("required_agreements")) {
            throw new Error("필수 약관 동의를 다시 확인해 주세요.");
          }
          throw new Error(
            "문의 접수 여부를 확인하지 못했어요. 같은 내용으로 다시 시도하거나 문의 기록을 확인해 주세요.",
          );
        }
        if (!data?.id) {
          throw new Error(
            "접수 결과를 확인하지 못했어요. 문의 기록을 확인해 주세요.",
          );
        }
        return { value: data as DemoInquiry, resultId: data.id as string };
      },
    );
    if (await this.currentOwner() !== owner) {
      throw new Error(
        "계정이 변경되어 문의 결과를 표시하지 않았어요. 원래 계정의 문의 기록을 확인해 주세요.",
      );
    }
    return result;
  }
  async fetch(id: string): Promise<DemoInquiry> {
    const { data, error } = await this.client
      .from("demo_inquiries")
      .select("*")
      .eq("id", id)
      .single();
    if (error) {
      throw new Error("문의 상태를 확인하지 못했어요. 다시 확인해 주세요.");
    }
    return data;
  }
  cancel(id: string) {
    return cancelDemoInquiry(this.client, id);
  }
  async claims(): Promise<ProjectClaim[]> {
    const { data, error } = await this.client.rpc("admin_project_claims");
    if (error) throw new Error("약국 연결 신청을 불러오지 못했어요.");
    return data ?? [];
  }
  async readProof(id: string): Promise<ProjectClaimProof> {
    const { data, error } = await this.client.rpc(
      "admin_read_project_claim_proof",
      { target_claim: id },
    );
    if (error) {
      throw new Error(
        "신청자 자료를 확인하지 못했어요. 관리자 권한과 자료 보완 상태를 확인해 주세요.",
      );
    }
    const sign = async (path: string) => {
      const { data, error } = await this.client.storage
        .from("staff-evidence")
        .createSignedUrl(path, 60);
      if (error) throw new Error("비공개 증빙을 열지 못했어요.");
      return data.signedUrl;
    };
    return {
      ...data,
      licenseUrl: await sign(data.license_path),
      affiliationUrl: await sign(data.affiliation_path),
    };
  }
  async connect(claimId: string, version = 0): Promise<void> {
    const { error } = await this.client.rpc("admin_review_project_claim", {
      target_claim: claimId,
      expected_version: version,
      decision: "approve",
      review_note: "",
      confirm_review: true,
    });
    if (error) {
      throw new Error(
        error.code === "40001" || error.message.includes("review_conflict")
          ? "신청 상태가 변경됐어요. 목록을 새로고침한 뒤 다시 확인해 주세요."
          : error.message.includes("claim_proof_required")
          ? "신청자 정보·번호·증빙을 먼저 보완해 주세요."
          : "약국을 연결하지 못했어요. 관리자 권한을 확인해 주세요.",
      );
    }
  }
  async reject(claimId: string, version: number, note: string): Promise<void> {
    const { error } = await this.client.rpc("admin_review_project_claim", {
      target_claim: claimId,
      expected_version: version,
      decision: "reject",
      review_note: note,
      confirm_review: false,
    });
    if (error) {
      throw new Error(
        error.code === "40001"
          ? "신청이 변경됐어요. 새로고침 후 검토해 주세요."
          : "반려 사유를 5자 이상 입력하고 권한을 확인해 주세요.",
      );
    }
  }
}
