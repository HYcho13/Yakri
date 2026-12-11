import { isActionable } from "./pharmacyRepository";
import type { PharmacyInquiry } from "./types";

export type InquiryFilter = "all" | "waiting" | "responded" | "ended";

export function inquiryState(
  inquiry: PharmacyInquiry,
  now = Date.now(),
): Exclude<InquiryFilter, "all"> {
  if (!isActionable(inquiry, now)) return "ended";
  return inquiry.respondedAt ? "responded" : "waiting";
}

export function filterInquiries(
  inquiries: PharmacyInquiry[],
  filter: InquiryFilter,
  query: string,
  now = Date.now(),
) {
  const normalized = query.trim().toLocaleLowerCase();
  return inquiries.filter(
    (inquiry) =>
      (filter === "all" || inquiryState(inquiry, now) === filter) &&
      (!normalized ||
        inquiry.items.some((item) =>
          item.displayName.toLocaleLowerCase().includes(normalized),
        )),
  );
}
