// @vitest-environment jsdom
import { cleanup, fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import { afterEach, expect, it, vi } from 'vitest';
import { LegalDocumentPage } from './LegalDocumentPage';
import { RemoteLegalDocumentRepository, type LegalDocument } from '../features/patient/legalDocumentRepository';

afterEach(() => { cleanup(); vi.unstubAllGlobals(); });

const documentData: LegalDocument = {
  title: '서버 개인정보 처리방침', effectiveDate: '2030-01-01', version: 'server-version-7', notice: '서버에서 가져온 안내',
  sections: [{ heading: '1. 처리 항목', paragraphs: ['서버 본문', '<img src=x onerror=alert(1)>'], items: ['이메일', '동의 시각'] }],
};

it('서버 문서·버전·목록을 표시하며 본문의 HTML을 실행하지 않는다', async () => {
  const { container } = render(<LegalDocumentPage document="privacy" repository={{ load: async () => documentData }} />);
  expect(await screen.findByRole('heading', { name: documentData.title })).toBeTruthy();
  expect(screen.getByText(/server-version-7/)).toBeTruthy();
  expect(within(screen.getByRole('article')).getAllByRole('listitem').length).toBe(2);
  expect(screen.getByText('<img src=x onerror=alert(1)>')).toBeTruthy();
  expect(container.querySelector('img')).toBeNull();
  expect(screen.getByRole('link', { name: '서비스 이용약관' }).getAttribute('href')).toBe('#/legal/terms');
});

it('문서 전환에서 중복 검색 링크를 제거하고 서버 조항 목차로 스크롤·포커스를 이동한다', async () => {
  render(<LegalDocumentPage document="privacy" repository={{ load: async () => documentData }} />);
  await screen.findByRole('heading', { name: documentData.title });
  expect(screen.queryByRole('link', { name: '웹으로 찾기' })).toBeNull();
  const heading = screen.getByRole('heading', { name: '처리 항목' });
  const scroll = vi.fn();
  heading.scrollIntoView = scroll;
  fireEvent.click(within(screen.getByRole('navigation', { name: '문서 목차' })).getByRole('button', { name: '1. 처리 항목' }));
  expect(scroll).toHaveBeenCalledOnce();
  expect(window.document.activeElement).toBe(heading);
});

it('문서 요청 실패를 알리고 재시도로 다시 읽는다', async () => {
  const load = vi.fn().mockRejectedValueOnce(new Error('연결 실패')).mockResolvedValueOnce(documentData);
  render(<LegalDocumentPage document="privacy" repository={{ load }} />);
  expect(await screen.findByRole('alert')).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: '다시 시도' }));
  expect(await screen.findByRole('heading', { name: documentData.title })).toBeTruthy();
  expect(load).toHaveBeenCalledTimes(2);
});

it('이전 문서 요청이 늦게 끝나도 새 문서를 덮어쓰지 않는다', async () => {
  let finish: (value: LegalDocument) => void = () => {};
  const load = vi.fn().mockImplementationOnce(() => new Promise<LegalDocument>((resolve) => { finish = resolve; }))
    .mockResolvedValueOnce({ ...documentData, title: '최신 서비스 이용약관' });
  const { rerender } = render(<LegalDocumentPage document="privacy" repository={{ load }} />);
  rerender(<LegalDocumentPage document="terms" repository={{ load }} />);
  expect(await screen.findByRole('heading', { name: '최신 서비스 이용약관' })).toBeTruthy();
  finish(documentData);
  await waitFor(() => expect(screen.queryByRole('heading', { name: documentData.title })).toBeNull());
});

it('JSON으로 원격 문서를 요청하며 HTML 및 잘못된 응답을 거부한다', async () => {
  const fetchMock = vi.fn().mockResolvedValueOnce(new Response(JSON.stringify(documentData), { headers: { 'content-type': 'application/json; charset=utf-8' } }))
    .mockResolvedValueOnce(new Response('<html>깨진 문서</html>', { headers: { 'content-type': 'text/plain' } }))
    .mockResolvedValueOnce(new Response('{}', { headers: { 'content-type': 'application/json' } }))
    .mockResolvedValueOnce(new Response('', { status: 503 }));
  vi.stubGlobal('fetch', fetchMock);
  const repository = new RemoteLegalDocumentRepository('https://configured.example.test');
  expect((await repository.load('privacy')).version).toBe('server-version-7');
  expect(fetchMock.mock.calls[0][0]).toBe('https://configured.example.test/functions/v1/legal/privacy?format=json');
  await expect(repository.load('terms')).rejects.toThrow('문서 형식');
  await expect(repository.load('terms')).rejects.toThrow('문서 내용');
  await expect(repository.load('terms')).rejects.toThrow('불러오지');
});
