import { describe, expect, it } from 'vitest';
import {
  aggregateResponseStatus,
  remainingSeconds,
  responseItemsForRpc,
  type PharmacyInquiryItem,
} from './types';

const items: PharmacyInquiryItem[] = [
  { id: 10, displayName: '약 A', dosageForm: null, strength: null },
  { id: 11, displayName: '약 B', dosageForm: null, strength: null },
];

describe('aggregateResponseStatus', () => {
  it('모든 품목이 있을 때 all_available을 반환한다', () => {
    expect(
      aggregateResponseStatus(items, {
        10: { status: 'available' },
        11: { status: 'available' },
      }),
    ).toBe('all_available');
  });

  it('후보 상담이 하나라도 있으면 consultation_possible을 반환한다', () => {
    expect(
      aggregateResponseStatus(items, {
        10: { status: 'available' },
        11: { status: 'consultation_possible' },
      }),
    ).toBe('consultation_possible');
  });

  it('빠진 품목이 있으면 제출을 거부한다', () => {
    expect(() => aggregateResponseStatus(items, { 10: { status: 'available' } })).toThrow(
      '모든 약품',
    );
  });

  it('상담 상태에만 후보명을 포함한다', () => {
    expect(
      responseItemsForRpc(items, {
        10: { status: 'consultation_possible', consultationCandidateDisplayName: ' 후보약 ' },
        11: { status: 'available', consultationCandidateDisplayName: '전송 금지' },
      }),
    ).toEqual([
      {
        inquiryItemId: 10,
        status: 'consultation_possible',
        consultationCandidateDisplayName: '후보약',
      },
      { inquiryItemId: 11, status: 'available' },
    ]);
  });
});

it('남은 시간은 음수가 되지 않는다', () => {
  expect(remainingSeconds('2026-09-18T00:00:00Z', Date.parse('2026-09-18T00:00:01Z'))).toBe(0);
});

