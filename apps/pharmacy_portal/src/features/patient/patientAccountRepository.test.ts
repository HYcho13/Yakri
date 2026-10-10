import { afterEach, expect, it, vi } from 'vitest';
import type { SupabaseClient } from '@supabase/supabase-js';
import { SupabasePatientAccountRepository } from './patientAccountRepository';

afterEach(() => vi.unstubAllGlobals());

it('로그인 표시는 저장된 세션에서 읽고 서버 사용자 조회를 기다리지 않는다', async () => {
  const getUser = vi.fn();
  const getSession = vi.fn().mockResolvedValue({ data: { session: { user: { id: 'test-user', email: 'cached@example.test' } } }, error: null });
  const client = { auth: { getSession, getUser } } as unknown as SupabaseClient;
  const repository = new SupabasePatientAccountRepository(client, 'https://configured.example.test');
  expect(await repository.currentUser()).toEqual({ id: 'test-user', email: 'cached@example.test' });
  expect(getUser).not.toHaveBeenCalled();
  getSession.mockResolvedValueOnce({ data: { session: null }, error: null });
  expect(await repository.currentUser()).toBeNull();
});

it('웹 내부 문서 링크를 제공하고 실제 서버 버전으로 동의 기록을 저장한다', async () => {
  const upsert = vi.fn().mockResolvedValue({ error: null });
  const client = {
    auth: { getUser: async () => ({ data: { user: { id: 'test-user' } }, error: null }) },
    from: () => ({ upsert }),
  } as unknown as SupabaseClient;
  vi.stubGlobal('fetch', vi.fn(async (url: string) => new Response(JSON.stringify({
    title: '서버 문서', effectiveDate: '2030-01-01', version: url.includes('/terms?') ? 'terms-server-v2' : 'privacy-server-v3', notice: '안내',
    sections: [{ heading: '제목', paragraphs: ['본문'], items: [] }],
  }), { headers: { 'content-type': 'application/json' } })));
  const repository = new SupabasePatientAccountRepository(client, 'https://configured.example.test');
  expect(repository.legalUrl('privacy')).toBe('#/legal/privacy');
  await repository.acceptRequiredAgreements();
  expect(upsert.mock.calls[0][0]).toEqual([
    { user_id: 'test-user', document_type: 'service_terms', document_version: 'terms-server-v2' },
    { user_id: 'test-user', document_type: 'privacy_policy', document_version: 'privacy-server-v3' },
  ]);
});

it('가입과 인증 재발송 모두 같은 운영 콜백을 명시한다', async () => {
  const signUp = vi.fn().mockResolvedValue({ data: { session: null }, error: null });
  const resend = vi.fn().mockResolvedValue({ error: null });
  const client = { auth: { signUp, resend } } as unknown as SupabaseClient;
  const repository = new SupabasePatientAccountRepository(client, 'https://configured.example.test');
  expect(await repository.signUp(' test@example.test ', 'test-password')).toBe('verify-email');
  await repository.resendConfirmation(' test@example.test ');
  expect(signUp).toHaveBeenCalledWith({ email: 'test@example.test', password: 'test-password', options: { emailRedirectTo: 'https://yakri-demo.pages.dev/?auth_callback=1' } });
  expect(resend).toHaveBeenCalledWith({ type: 'signup', email: 'test@example.test', options: { emailRedirectTo: 'https://yakri-demo.pages.dev/?auth_callback=1' } });
});
