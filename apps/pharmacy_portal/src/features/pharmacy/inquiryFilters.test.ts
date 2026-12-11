import { describe, expect, it } from "vitest";
import { filterInquiries, inquiryState } from "./inquiryFilters";
import type { PharmacyInquiry } from "./types";

const now = Date.parse("2026-11-12T01:00:00Z");
const waiting: PharmacyInquiry = {
  id: "waiting",
  status: "open",
  distanceMeters: 100,
  createdAt: new Date(now - 60_000).toISOString(),
  expiresAt: new Date(now + 60_000).toISOString(),
  items: [
    { id: 1, displayName: "첫약", dosageForm: null, strength: null },
    { id: 2, displayName: "둘째약 ABC", dosageForm: null, strength: null },
  ],
  respondedAt: null,
  responseExpiresAt: null,
};

describe("inquiry filters", () => {
  it("응답이 있어도 문의 만료 시각부터는 종료로 분류한다", () => {
    const responded = { ...waiting, respondedAt: new Date(now).toISOString() };
    expect(inquiryState(waiting, now)).toBe("waiting");
    expect(inquiryState(responded, now)).toBe("responded");
    expect(inquiryState(responded, Date.parse(responded.expiresAt))).toBe(
      "ended",
    );
    expect(inquiryState({ ...waiting, status: "cancelled" }, now)).toBe(
      "ended",
    );
  });

  it("모든 품목에서 검색하며 원본 순서와 목록을 보존한다", () => {
    const second = { ...waiting, id: "second" };
    const source = [second, waiting];
    expect(filterInquiries(source, "waiting", " abc ", now)).toEqual(source);
    expect(filterInquiries(source, "ended", "", now)).toEqual([]);
    expect(source).toEqual([second, waiting]);
  });
});
