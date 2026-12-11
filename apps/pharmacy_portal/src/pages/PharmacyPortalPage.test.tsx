// @vitest-environment jsdom

import { cleanup, fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import { afterEach, describe, expect, it } from 'vitest';
import type { PharmacyRepository } from '../features/pharmacy/pharmacyRepository';
import type { PharmacyClaimRequest, PharmacyClaimRequestDraft, PharmacyInquiry, ResponseDrafts } from '../features/pharmacy/types';
import { PharmacyPortalPage } from './PharmacyPortalPage';

afterEach(cleanup);

const inquiry: PharmacyInquiry = {
  id: '12345678-1234-1234-1234-123456789012',
  status: 'open',
  distanceMeters: 420,
  createdAt: '2026-09-18T09:00:00Z',
  expiresAt: '2099-09-18T09:10:00Z',
  items: [
    { id: 10, displayName: '세파클러캡슐 250mg', dosageForm: '캡슐', strength: '250mg' },
    { id: 11, displayName: '록소프로펜정', dosageForm: '정', strength: null },
  ],
  respondedAt: null,
  responseExpiresAt: null,
};

class FakePharmacyRepository implements PharmacyRepository {
  constructor(
    private email: string | null,
    private readonly inquiries: PharmacyInquiry[] = [],
    private hasMembership = true,
  ) {}

  submitted: { inquiryId: string; pharmacyId: string; drafts: ResponseDrafts } | null = null;
  signInAttempt: { email: string; password: string } | null = null;
  claimSubmitted: PharmacyClaimRequestDraft | null = null;
  pendingClaim: PharmacyClaimRequest | null = null;

  async currentUserEmail() { return this.email; }

  async signIn(email: string, password: string) {
    this.signInAttempt = { email, password };
    this.email = email;
  }

  async signOut() { this.email = null; }

  async fetchMemberships() {
    return this.email && this.hasMembership
      ? [{ pharmacyId: 'pharmacy-1', pharmacyName: '한길약국', role: 'owner' as const }]
      : [];
  }

  async fetchPendingClaimRequest() { return this.pendingClaim; }

  async uploadClaimEvidence(_file:File,kind:'license'|'affiliation'){return 'test-owner/'+kind;}

  async submitClaimRequest(draft: PharmacyClaimRequestDraft) {
    this.claimSubmitted = draft;
    this.pendingClaim = { pharmacyName: draft.pharmacyName, status: 'pending', createdAt: new Date().toISOString() };
  }

  async fetchInquiries() { return this.inquiries; }

  async submitResponse(target: PharmacyInquiry, pharmacyId: string, drafts: ResponseDrafts) {
    this.submitted = { inquiryId: target.id, pharmacyId, drafts };
  }

  watchResponses() { return () => undefined; }
}

describe('PharmacyPortalPage', () => {
  it('상태 필터와 검색은 모든 품목을 확인하고 작성 중 응답을 유지한다', async () => {
    const ended = { ...inquiry, id: 'ended', status: 'expired' as const };
    const responded = { ...inquiry, id: 'responded', respondedAt: new Date().toISOString() };
    render(<PharmacyPortalPage repository={new FakePharmacyRepository('pharmacist@example.com', [inquiry, ended, responded])} />);
    await screen.findByText('한길약국');
    const filters = within(screen.getByRole('navigation', { name: '문의 상태' }));
    fireEvent.click(within(screen.getAllByRole('group')[0]).getByLabelText(/원처방약 있음/));
    expect((screen.getByRole('progressbar') as HTMLProgressElement).value).toBe(1);
    fireEvent.click(filters.getByRole('button', { name: '종료 1' }));
    expect(screen.getByText('이 문의는 만료되었거나 종료되어 더 이상 응답할 수 없어요.')).toBeTruthy();
    fireEvent.click(filters.getByRole('button', { name: '응답 대기 1' }));
    expect((within(screen.getAllByRole('group')[0]).getByLabelText(/원처방약 있음/) as HTMLInputElement).checked).toBe(true);
    fireEvent.change(screen.getByLabelText('문의 약품명 검색'), { target: { value: '록소프로펜' } });
    expect(screen.getByRole('status').textContent).toBe('1건 표시 · 전체 3건');
    fireEvent.change(screen.getByLabelText('문의 약품명 검색'), { target: { value: '일치하지않는약' } });
    expect(screen.getByText('조건에 맞는 문의가 없어요')).toBeTruthy();
    fireEvent.click(screen.getByRole('button', { name: '검색·필터 초기화' }));
    expect(screen.getByRole('status').textContent).toBe('3건 표시 · 전체 3건');
    expect((screen.getByRole('progressbar') as HTMLProgressElement).value).toBe(1);
  });

  it('미확인 품목으로 이동하고 모든 품목을 직접 확인해야 전송할 수 있다', async () => {
    const repository = new FakePharmacyRepository('pharmacist@example.com', [inquiry]);
    render(<PharmacyPortalPage repository={repository} />);
    await screen.findByText('한길약국');
    const fieldsets = screen.getAllByRole('group');
    fireEvent.click(within(fieldsets[0]).getByLabelText(/원처방약 있음/));
    fireEvent.click(screen.getByRole('button', { name: '미확인 품목으로 이동' }));
    expect(document.activeElement).toBe(fieldsets[1]);
    expect((screen.getByRole('button', { name: '약국 직접 응답 보내기' }) as HTMLButtonElement).disabled).toBe(true);
    fireEvent.click(within(fieldsets[1]).getByLabelText(/없음/));
    expect((screen.getByRole('progressbar') as HTMLProgressElement).value).toBe(2);
    expect(screen.queryByRole('button', { name: '미확인 품목으로 이동' })).toBeNull();
    expect((screen.getByRole('button', { name: '약국 직접 응답 보내기' }) as HTMLButtonElement).disabled).toBe(false);
  });
  it('세션이 없으면 로그인 폼을 표시한다', async () => {
    render(<PharmacyPortalPage repository={new FakePharmacyRepository(null)} />);

    expect(await screen.findByText('약국 계정으로 로그인해 주세요')).toBeTruthy();
    expect(screen.getByLabelText('이메일')).toBeTruthy();
    expect(screen.getByLabelText('비밀번호')).toBeTruthy();
  });

  it('로그인 폼 제출 후 문의함으로 전환된다', async () => {
    const repository = new FakePharmacyRepository(null, [inquiry]);
    render(<PharmacyPortalPage repository={repository} />);

    await screen.findByText('약국 계정으로 로그인해 주세요');
    fireEvent.change(screen.getByLabelText('이메일'), { target: { value: 'pharmacist@example.com' } });
    fireEvent.change(screen.getByLabelText('비밀번호'), { target: { value: 'correct-horse' } });
    fireEvent.click(screen.getByRole('button', { name: '로그인' }));

    expect(await screen.findByText('한길약국')).toBeTruthy();
    expect(repository.signInAttempt).toEqual({ email: 'pharmacist@example.com', password: 'correct-horse' });
  });

  it('로그인했지만 연결된 약국이 없으면 연결 요청 폼을 제출할 수 있다', async () => {
    const repository = new FakePharmacyRepository('pharmacist@example.com', [], false);
    render(<PharmacyPortalPage repository={repository} />);

    await screen.findByText('약국 계정 연결 신청');
    fireEvent.change(screen.getByLabelText('약국명'),{target:{value:'한길약국'}});
    fireEvent.change(screen.getByLabelText('약국 주소'),{target:{value:'서울시 어딘가 123'}});
    fireEvent.change(screen.getByLabelText('신청자 이름'),{target:{value:'검증 신청자'}});
    fireEvent.change(screen.getByLabelText('연락처'),{target:{value:'01000000000'}});
    fireEvent.change(screen.getByLabelText('사업자등록번호'),{target:{value:'0000000000'}});
    fireEvent.change(screen.getByLabelText('약사 면허번호'),{target:{value:'12345'}});
    expect((screen.getByRole('button',{name:'가입 검토 신청'}) as HTMLButtonElement).disabled).toBe(true);
    fireEvent.click(screen.getByRole('checkbox',{name:/필수 정보 수집/}));
    fireEvent.change(screen.getByLabelText('약사 면허 증빙'),{target:{files:[new File(['test'],'license.png',{type:'image/png'})]}});await screen.findByText('license.png');
    fireEvent.change(screen.getByLabelText('사업자·약국 소속 증빙'),{target:{files:[new File(['test'],'affiliation.pdf',{type:'application/pdf'})]}});await screen.findByText('affiliation.pdf');
    fireEvent.click(screen.getByRole('button',{name:'가입 검토 신청'}));
    expect(await screen.findByText('약국 계정 연결 신청을 접수했어요')).toBeTruthy();
    expect(repository.claimSubmitted).toMatchObject({pharmacyName:'한길약국',applicantName:'검증 신청자',phoneNumber:'01000000000',businessNumber:'0000000000',licenseNumber:'12345',collectionConsent:true});

  });

  it('활성 약국 문의의 모든 품목을 선택한 뒤 한 번 제출한다', async () => {
    const repository = new FakePharmacyRepository('pharmacist@example.com', [inquiry]);
    render(<PharmacyPortalPage repository={repository} />);

    expect(await screen.findByText('한길약국')).toBeTruthy();
    expect(screen.getAllByText('세파클러캡슐 250mg')).toHaveLength(2);
    expect(screen.getByText('록소프로펜정')).toBeTruthy();
    const fieldsets = screen.getAllByRole('group');
    fireEvent.click(within(fieldsets[0]).getByLabelText(/원처방약 있음/));
    fireEvent.click(within(fieldsets[1]).getByLabelText(/없음/));
    fireEvent.click(screen.getByRole('button', { name: '약국 직접 응답 보내기' }));

    await waitFor(() => expect(repository.submitted).not.toBeNull());
    expect(repository.submitted).toEqual({
      inquiryId: inquiry.id,
      pharmacyId: 'pharmacy-1',
      drafts: {
        10: { status: 'available' },
        11: { status: 'unavailable' },
      },
    });
    expect(await screen.findAllByText(/응답을 전송했어요/)).toHaveLength(2);
  });

  it('3분 응답 목표와 문의 만료 시간을 별도로 표시한다', async () => {
    const now = Date.now();
    const currentInquiry = {
      ...inquiry,
      createdAt: new Date(now - 30_000).toISOString(),
      expiresAt: new Date(now + 9 * 60_000).toISOString(),
    };
    render(<PharmacyPortalPage repository={new FakePharmacyRepository('pharmacist@example.com', [currentInquiry])} />);

    expect(await screen.findByText('한길약국')).toBeTruthy();
    expect(screen.getAllByText(/3분 목표 02:/)).toHaveLength(2);
    expect(screen.getAllByText(/문의 만료까지 09:/)).toHaveLength(2);
  });

  it('3분 목표가 지나도 문의 만료 전에는 응답을 허용한다', async () => {
    const now = Date.now();
    const lateInquiry = {
      ...inquiry,
      createdAt: new Date(now - 4 * 60_000).toISOString(),
      expiresAt: new Date(now + 6 * 60_000).toISOString(),
    };
    render(<PharmacyPortalPage repository={new FakePharmacyRepository('pharmacist@example.com', [lateInquiry])} />);

    expect(await screen.findByText('한길약국')).toBeTruthy();
    expect(screen.getAllByText(/3분 목표 지남/)).toHaveLength(2);
    expect(screen.getByRole('button', { name: '약국 직접 응답 보내기' }).hasAttribute('disabled')).toBe(true);
    const fieldsets = screen.getAllByRole('group');
    fireEvent.click(within(fieldsets[0]).getByLabelText(/원처방약 있음/));
    fireEvent.click(within(fieldsets[1]).getByLabelText(/없음/));
    expect(screen.getByRole('button', { name: '약국 직접 응답 보내기' }).hasAttribute('disabled')).toBe(false);
  });
});
