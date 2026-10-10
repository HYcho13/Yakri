import { SupabaseStaffWorkspaceRepository } from './staffWorkspaceRepository';
import { sharedSupabaseClient } from '../../services/supabaseClient';
import { type RealtimeChannel, type SupabaseClient } from '@supabase/supabase-js';
import {
  aggregateResponseStatus,
  responseItemsForRpc,
  type PharmacyClaimRequest,
  type PharmacyClaimRequestDraft,
  type PharmacyInquiry,
  type PharmacyInquiryItem,
  type PharmacyMembership,
  type ResponseDrafts,
} from './types';

type Row = Record<string, unknown>;

export class PharmacyRepositoryError extends Error {}

export interface PharmacyRepository {
  currentUserEmail(): Promise<string | null>;
  signIn(email: string, password: string): Promise<void>;
  signOut(): Promise<void>;
  fetchMemberships(): Promise<PharmacyMembership[]>;
  fetchPendingClaimRequest(): Promise<PharmacyClaimRequest | null>;
  submitClaimRequest(draft: PharmacyClaimRequestDraft): Promise<void>;
  ownClaimDraft?():Promise<PharmacyClaimRequestDraft|null>;
  uploadClaimEvidence?(file:File,kind:'license'|'affiliation'):Promise<string>;
  fetchInquiries(pharmacyId: string): Promise<PharmacyInquiry[]>;
  submitResponse(
    inquiry: PharmacyInquiry,
    pharmacyId: string,
    drafts: ResponseDrafts,
  ): Promise<void>;
  watchResponses(inquiryId: string, onChange: () => void): () => void;
}

export function createConfiguredRepository(): PharmacyRepository | null {
  const url = import.meta.env.VITE_SUPABASE_URL?.trim();
  const publishableKey = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
  if (!url || !publishableKey) return null;
  return new SupabasePharmacyRepository(
    sharedSupabaseClient(url, publishableKey),
  );
}

export class SupabasePharmacyRepository implements PharmacyRepository {
  constructor(private readonly client: SupabaseClient) {}

  async currentUserEmail() {
    const { data, error } = await this.client.auth.getUser();
    if (error && error.name !== 'AuthSessionMissingError') throw friendlyError(error);
    return data.user?.email ?? null;
  }

  async signIn(email: string, password: string) {
    const { error } = await this.client.auth.signInWithPassword({ email, password });
    if (error) throw friendlySignInError(error);
  }

  async signOut() {
    await this.client.auth.signOut();
  }

  async fetchPendingClaimRequest(): Promise<PharmacyClaimRequest | null> {
    const { data, error } = await this.client.rpc('own_pending_project_claim');
    if (error) throw friendlyError(error);
    if (!data) return null;
    return {
      pharmacyName: String(data.pharmacy_name),
      status: data.status as PharmacyClaimRequest['status'],
      createdAt: String(data.created_at),
      address: data.address as string,
      proofComplete: data.proof_complete===true,
      projectApproved: data.project_approved===true,
      reviewNote:data.review_note as string|null,reviewVersion:data.review_version as number,
    };
  }

  async ownClaimDraft():Promise<PharmacyClaimRequestDraft|null>{
    const {data,error}=await this.client.rpc('read_own_project_claim_application');
    if(error)throw new PharmacyRepositoryError('기존 신청 자료를 불러오지 못했어요.');if(!data)return null;
    return {pharmacyName:data.pharmacy_name,address:data.address,note:data.note??'',applicantName:data.applicant_name??'',phoneNumber:data.contact_phone??'',businessNumber:data.business_number??'',licenseNumber:data.license_number??'',birthDate:data.birth_date??undefined,licenseObject:data.license_path??undefined,affiliationObject:data.affiliation_path??undefined};
  }
  async uploadClaimEvidence(file:File,kind:'license'|'affiliation') {
    return new SupabaseStaffWorkspaceRepository(this.client,'').uploadEvidence(file,kind);
  }
  async submitClaimRequest(draft: PharmacyClaimRequestDraft) {
    const {error}=await this.client.rpc('submit_project_claim_application',{
      pharmacy_name:draft.pharmacyName,pharmacy_address:draft.address,applicant_name:draft.applicantName,
      contact_phone:draft.phoneNumber,business_number:draft.businessNumber,license_number:draft.licenseNumber,
      license_object:draft.licenseObject,affiliation_object:draft.affiliationObject,accepted_collection_consent:draft.collectionConsent===true,
      birth_date:draft.birthDate||null,accepted_birth_consent:draft.birthConsent===true,application_note:draft.note||'',
    });
    if(error) throw new PharmacyRepositoryError('신청을 저장하지 못했어요. 신청자 정보·번호·증빙·동의를 확인해 주세요.');
  }

  async fetchMemberships(): Promise<PharmacyMembership[]> {
    const { data, error } = await this.client
      .from('pharmacy_members')
      .select('pharmacy_id, member_role, pharmacy:pharmacies(display_name)')
      .eq('membership_status', 'active')
      .is('revoked_at', null);
    if (error) throw friendlyError(error);
    return ((data ?? []) as Row[]).map((row) => {
      const pharmacy = row.pharmacy as Row | null;
      return {
        pharmacyId: String(row.pharmacy_id),
        pharmacyName: String(pharmacy?.display_name ?? '소속 약국'),
        role: row.member_role === 'owner' ? 'owner' : 'staff',
      };
    });
  }

  async fetchInquiries(pharmacyId: string): Promise<PharmacyInquiry[]> {
    const { data: targetData, error: targetError } = await this.client
      .from('inquiry_targets')
      .select('inquiry_id, distance_meters')
      .eq('pharmacy_id', pharmacyId);
    if (targetError) throw friendlyError(targetError);
    const targets = (targetData ?? []) as Row[];
    if (targets.length === 0) return [];

    const inquiryIds = targets.map((row) => String(row.inquiry_id));
    const [{ data: inquiries, error: inquiryError }, { data: items, error: itemError }, { data: responses, error: responseError }] =
      await Promise.all([
        this.client
          .from('inquiries')
          .select('id, status, created_at, expires_at')
          .in('id', inquiryIds),
        this.client
          .from('inquiry_items')
          .select('id, inquiry_id, item_position, display_name, dosage_form, strength')
          .in('inquiry_id', inquiryIds)
          .order('item_position'),
        this.client
          .from('pharmacy_responses')
          .select('inquiry_id, responded_at, expires_at')
          .eq('pharmacy_id', pharmacyId)
          .in('inquiry_id', inquiryIds),
      ]);
    const error = inquiryError ?? itemError ?? responseError;
    if (error) throw friendlyError(error);

    const itemsByInquiry = new Map<string, PharmacyInquiryItem[]>();
    for (const row of (items ?? []) as Row[]) {
      const inquiryId = String(row.inquiry_id);
      const current = itemsByInquiry.get(inquiryId) ?? [];
      current.push({
        id: Number(row.id),
        displayName: String(row.display_name),
        dosageForm: row.dosage_form ? String(row.dosage_form) : null,
        strength: row.strength ? String(row.strength) : null,
      });
      itemsByInquiry.set(inquiryId, current);
    }

    const targetByInquiry = new Map(
      targets.map((row) => [String(row.inquiry_id), Number(row.distance_meters)]),
    );
    const responseByInquiry = new Map(
      ((responses ?? []) as Row[]).map((row) => [String(row.inquiry_id), row]),
    );
    const result = ((inquiries ?? []) as Row[]).map((row): PharmacyInquiry => {
      const id = String(row.id);
      const response = responseByInquiry.get(id);
      return {
        id,
        status: row.status as PharmacyInquiry['status'],
        distanceMeters: targetByInquiry.get(id) ?? 0,
        createdAt: String(row.created_at),
        expiresAt: String(row.expires_at),
        items: itemsByInquiry.get(id) ?? [],
        respondedAt: response ? String(response.responded_at) : null,
        responseExpiresAt: response ? String(response.expires_at) : null,
      };
    });
    return result.sort((left, right) => {
      const activeDifference = Number(isActionable(right)) - Number(isActionable(left));
      const responseDifference = Number(Boolean(left.respondedAt)) - Number(Boolean(right.respondedAt));
      return activeDifference
        || responseDifference
        || Date.parse(left.expiresAt) - Date.parse(right.expiresAt);
    });
  }

  async submitResponse(
    inquiry: PharmacyInquiry,
    pharmacyId: string,
    drafts: ResponseDrafts,
  ) {
    const responseStatus = aggregateResponseStatus(inquiry.items, drafts);
    const { error } = await this.client.rpc('submit_pharmacy_response', {
      target_inquiry_id: inquiry.id,
      target_pharmacy_id: pharmacyId,
      response_status: responseStatus,
      response_items: responseItemsForRpc(inquiry.items, drafts),
    });
    if (error) throw friendlyError(error);
  }

  watchResponses(inquiryId: string, onChange: () => void) {
    let channel: RealtimeChannel | null = this.client
      .channel(`pharmacy-inquiry-${inquiryId}`)
      .on(
        'postgres_changes',
        {
          event: '*',
          schema: 'public',
          table: 'pharmacy_responses',
          filter: `inquiry_id=eq.${inquiryId}`,
        },
        onChange,
      )
      .subscribe();
    return () => {
      if (channel) void this.client.removeChannel(channel);
      channel = null;
    };
  }
}

export function isActionable(inquiry: PharmacyInquiry, now = Date.now()) {
  return inquiry.status === 'open' && Date.parse(inquiry.expiresAt) > now;
}

function friendlyClaimError(error: { message: string; code?: string }) {
  if (error.code === '23505') {
    return new PharmacyRepositoryError('이미 검토 대기 중인 요청이 있어요. 운영팀 확인을 기다려 주세요.');
  }
  return new PharmacyRepositoryError('요청을 제출하지 못했어요. 잠시 후 다시 시도해 주세요.');
}

function friendlySignInError(error: { message: string }) {
  const message = error.message.toLowerCase();
  if (message.includes('invalid') || message.includes('credentials')) {
    return new PharmacyRepositoryError('이메일 또는 비밀번호가 올바르지 않아요.');
  }
  if (message.includes('confirm')) {
    return new PharmacyRepositoryError('이메일 인증이 아직 완료되지 않았어요.');
  }
  return new PharmacyRepositoryError('로그인하지 못했어요. 잠시 후 다시 시도해 주세요.');
}

function friendlyError(error: { message: string }) {
  const message = error.message.toLowerCase();
  if (message.includes('jwt') || message.includes('session')) {
    return new PharmacyRepositoryError('로그인이 만료됐어요. 다시 로그인해 주세요.');
  }
  if (message.includes('inquiry_not_open')) {
    return new PharmacyRepositoryError('문의 시간이 끝났어요. 목록을 새로 확인해 주세요.');
  }
  return new PharmacyRepositoryError('요청을 처리하지 못했어요. 잠시 후 다시 시도해 주세요.');
}
