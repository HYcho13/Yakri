// @vitest-environment jsdom

import { cleanup, fireEvent, render, screen, waitFor } from '@testing-library/react';
import { afterEach, describe, expect, it } from 'vitest';
import type { AccountDeletionRepository } from '../features/account/accountDeletionRepository';
import { DeleteAccountPage } from './DeleteAccountPage';

afterEach(cleanup);

class FakeAccountDeletionRepository implements AccountDeletionRepository {
  request: { email: string; password: string } | null = null;

  async deleteAccount(email: string, password: string) {
    this.request = { email, password };
  }
}

describe('DeleteAccountPage', () => {
  it('모든 파괴적 확인이 끝나기 전에는 삭제를 막는다', () => {
    render(<DeleteAccountPage repository={new FakeAccountDeletionRepository()} />);

    const button = screen.getByRole('button', { name: '내 계정과 서버 데이터 영구 삭제' });
    expect((button as HTMLButtonElement).disabled).toBe(true);

    fireEvent.change(screen.getByLabelText('이메일'), { target: { value: 'qa@example.com' } });
    fireEvent.change(screen.getByLabelText('비밀번호'), { target: { value: 'correct-password' } });
    fireEvent.change(screen.getByLabelText(/^확인 문구/), { target: { value: '삭제' } });
    fireEvent.click(screen.getByLabelText('삭제 대상과 복구 불가 안내를 확인했습니다.'));

    expect((button as HTMLButtonElement).disabled).toBe(true);
  });

  it('정확한 확인 뒤 계정 삭제를 한 번 요청하고 완료 상태를 보여준다', async () => {
    const repository = new FakeAccountDeletionRepository();
    render(<DeleteAccountPage repository={repository} />);

    fireEvent.change(screen.getByLabelText('이메일'), { target: { value: ' qa@example.com ' } });
    fireEvent.change(screen.getByLabelText('비밀번호'), { target: { value: 'correct-password' } });
    fireEvent.change(screen.getByLabelText(/^확인 문구/), { target: { value: '계정 삭제' } });
    fireEvent.click(screen.getByLabelText('삭제 대상과 복구 불가 안내를 확인했습니다.'));
    fireEvent.click(screen.getByRole('button', { name: '내 계정과 서버 데이터 영구 삭제' }));

    await waitFor(() => expect(repository.request).toEqual({
      email: 'qa@example.com',
      password: 'correct-password',
    }));
    expect(await screen.findByText('계정과 서버 데이터를 삭제했어요')).toBeTruthy();
  });
});
