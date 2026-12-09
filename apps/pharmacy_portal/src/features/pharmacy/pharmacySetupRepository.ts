import {
  sharedSupabaseClient,
  withDeadline,
} from "../../services/supabaseClient";

export type SetupFields = {
  address: string;
  phone: string;
  hours: string;
  inventory_source: "csv" | "pending";
};

export type PharmacySetup = SetupFields & {
  pharmacy_name: string;
  version: number;
  updated_at: string | null;
  inventory_count: number;
};

export type SetupPharmacy = { id: string; name: string; address: string };

export type GuidePublication = {
  hours: string | null;
  stock_enabled: boolean;
  version: number;
};

export interface PharmacySetupRepository {
  readGuidePublication?(id: string): Promise<GuidePublication>;
  saveGuidePublication?(
    id: string,
    version: number,
    hoursVersion: number | null,
    stock: boolean,
  ): Promise<GuidePublication>;
  findPharmacies(query: string): Promise<SetupPharmacy[]>;
  read(id: string): Promise<PharmacySetup>;
  save(
    id: string,
    version: number,
    fields: SetupFields,
  ): Promise<PharmacySetup>;
}

export class SetupDraftConflict extends Error {}

export function createPharmacySetupRepository():
  | PharmacySetupRepository
  | null {
  const url = import.meta.env.VITE_SUPABASE_URL?.trim();
  const key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
  if (!url || !key) return null;
  const client = sharedSupabaseClient(url, key);
  async function rpc<T>(name: string, params: Record<string, unknown>) {
    const { data, error } = await withDeadline(
      Promise.resolve(client.rpc(name, params)),
    );
    if (error?.code === "PT409" || error?.code === "40001") {
      throw new SetupDraftConflict();
    }
    if (error) {
      throw new Error(
        "약국 초기 설정에 연결하지 못했어요. 권한이나 서버 상태를 확인해 주세요.",
      );
    }
    return data as T;
  }
  return {
    readGuidePublication: (id) =>
      rpc<GuidePublication>("pharmacy_guide_publication", { pharmacy_id: id }),
    saveGuidePublication: (id, version, hoursVersion, stock) =>
      rpc<GuidePublication>("pharmacy_guide_publication", {
        pharmacy_id: id,
        expected_version: version,
        publish_hours: hoursVersion !== null,
        publish_stock: stock,
        hours_draft_version: hoursVersion,
      }),
    findPharmacies: (query) =>
      rpc<SetupPharmacy[]>("admin_pharmacy_list", { search_text: query }),
    read: (id) =>
      rpc<PharmacySetup>("pharmacy_setup_draft", { selected_pharmacy_id: id }),
    save: (id, version, draft) =>
      rpc<PharmacySetup>("pharmacy_setup_draft", {
        selected_pharmacy_id: id,
        expected_version: version,
        draft,
      }),
  };
}
