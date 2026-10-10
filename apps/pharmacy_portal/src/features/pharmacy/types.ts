export type ItemResponseStatus =
  | 'available'
  | 'consultation_possible'
  | 'unavailable'
  | 'checking';

export type AggregateResponseStatus =
  | 'all_available'
  | 'partial'
  | 'consultation_possible'
  | 'unavailable'
  | 'checking';

export type PharmacyMembership = {
  pharmacyId: string;
  pharmacyName: string;
  role: 'owner' | 'staff';
};

export type PharmacyClaimRequestDraft = {
  pharmacyName: string;
  address: string;
  applicantName?: string;
  businessNumber?: string;
  licenseNumber?: string;
  birthDate?: string;
  birthConsent?: boolean;
  collectionConsent?: boolean;
  licenseObject?: string;
  affiliationObject?: string;
  phoneNumber?: string;
  note?: string;
};

export type PharmacyClaimRequestStatus = 'pending' | 'approved' | 'rejected';

export type PharmacyClaimRequest = {
  pharmacyName: string;
  status: PharmacyClaimRequestStatus;
  createdAt: string;
  address?: string;
  proofComplete?: boolean;
  projectApproved?: boolean;
  reviewNote?:string|null;reviewVersion?:number;
};

export type PharmacyInquiryItem = {
  id: number;
  displayName: string;
  dosageForm: string | null;
  strength: string | null;
};

export type PharmacyInquiry = {
  id: string;
  status: 'open' | 'completed' | 'cancelled' | 'expired';
  distanceMeters: number;
  createdAt: string;
  expiresAt: string;
  items: PharmacyInquiryItem[];
  respondedAt: string | null;
  responseExpiresAt: string | null;
};

export type ItemResponseDraft = {
  status: ItemResponseStatus;
  consultationCandidateDisplayName?: string;
};

export type ResponseDrafts = Record<number, ItemResponseDraft>;

export function aggregateResponseStatus(
  inquiryItems: PharmacyInquiryItem[],
  drafts: ResponseDrafts,
): AggregateResponseStatus {
  const statuses = inquiryItems.map((item) => drafts[item.id]?.status);
  if (statuses.some((status) => status === undefined)) {
    throw new Error('모든 약품의 상태를 선택해 주세요.');
  }
  if (statuses.every((status) => status === 'available')) return 'all_available';
  if (statuses.every((status) => status === 'unavailable')) return 'unavailable';
  if (statuses.some((status) => status === 'consultation_possible')) {
    return 'consultation_possible';
  }
  if (statuses.some((status) => status === 'checking')) return 'checking';
  return 'partial';
}

export function responseItemsForRpc(
  inquiryItems: PharmacyInquiryItem[],
  drafts: ResponseDrafts,
) {
  aggregateResponseStatus(inquiryItems, drafts);
  return inquiryItems.map((item) => {
    const draft = drafts[item.id];
    return {
      inquiryItemId: item.id,
      status: draft.status,
      ...(draft.status === 'consultation_possible' &&
      draft.consultationCandidateDisplayName?.trim()
        ? {
            consultationCandidateDisplayName:
              draft.consultationCandidateDisplayName.trim(),
          }
        : {}),
    };
  });
}

export function remainingSeconds(expiresAt: string, now = Date.now()) {
  return Math.max(0, Math.ceil((new Date(expiresAt).getTime() - now) / 1000));
}

