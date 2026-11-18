import { sharedSupabaseClient } from "../../services/supabaseClient";
import { type SupabaseClient } from "@supabase/supabase-js";
export interface DemoInquiry {
  id: string;
  pharmacy_name: string;
  medicine_items: { displayName: string }[];
  status: "queued" | "received" | "responded" | "cancelled";
  response_items?: { displayName: string; status: string }[];
  responded_at?: string | null;
  response_expires_at?: string | null;
  response_origin?: "staff_manual" | "demo_auto";
  created_at: string;
  expires_at: string;
  received_at: string | null;
}
export interface DemoRepository {
  signedIn(): Promise<boolean>;
  signIn(email: string, password: string): Promise<void>;
  list(): Promise<DemoInquiry[]>;
  cancel(id: string): Promise<DemoInquiry>;
  watchAuth(listener: () => void): () => void;
}
export function createDemoRepository(): DemoRepository | null {
  const url = import.meta.env.VITE_SUPABASE_URL?.trim();
  const key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
  return url && key
    ? new SupabaseDemoRepository(sharedSupabaseClient(url, key))
    : null;
}
export class SupabaseDemoRepository implements DemoRepository {
  constructor(private readonly client: SupabaseClient) {}
  async signedIn() {
    const { data, error } = await this.client.auth.getUser();
    if (error && error.name !== "AuthSessionMissingError")
      throw new Error("로그인 상태를 확인하지 못했어요.");
    return !!data.user;
  }
  async signIn(email: string, password: string) {
    const { error } = await this.client.auth.signInWithPassword({
      email,
      password,
    });
    if (error) throw new Error("이메일과 비밀번호를 확인해 주세요.");
  }
  async list() {
    const { data, error } = await this.client
      .from("demo_inquiries")
      .select(
        "id,pharmacy_name,medicine_items,status,created_at,expires_at,received_at,response_items,responded_at,response_expires_at,response_origin",
      )
      .order("created_at", { ascending: false })
      .limit(50);
    if (error) throw new Error("문의 수신함을 불러오지 못했어요.");
    return data as DemoInquiry[];
  }
  cancel(id: string) {
    return cancelDemoInquiry(this.client, id);
  }
  watchAuth(listener: () => void) {
    let userId: string | null | undefined;
    const { data } = this.client.auth.onAuthStateChange((event, session) => {
      const next = session?.user.id ?? null;
      if (event === "INITIAL_SESSION") {
        userId = next;
        return;
      }
      const changed = userId !== next;
      userId = next;
      if (changed || event === "SIGNED_OUT" || event === "USER_UPDATED")
        listener();
    });
    return () => data.subscription.unsubscribe();
  }
}

export async function cancelDemoInquiry(
  client: SupabaseClient,
  id: string,
): Promise<DemoInquiry> {
  const { data, error } = await client.rpc("cancel_demo_inquiry", {
    target_inquiry_id: id,
  });
  if (error)
    throw new Error(
      "취소하지 못했어요. 담당자 수신 또는 만료 여부를 다시 확인해 주세요.",
    );
  if (!data?.id)
    throw new Error(
      "취소 결과를 확인하지 못했어요. 상태를 다시 확인해 주세요.",
    );
  return data as DemoInquiry;
}
