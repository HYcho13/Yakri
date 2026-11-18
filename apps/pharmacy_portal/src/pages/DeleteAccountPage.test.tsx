// @vitest-environment jsdom

import {
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
import { afterEach, describe, expect, it } from "vitest";
import type { AccountDeletionRepository } from "../features/account/accountDeletionRepository";
import { DeleteAccountPage } from "./DeleteAccountPage";

afterEach(cleanup);

class FakeAccountDeletionRepository implements AccountDeletionRepository {
  request: { email: string; password: string } | null = null;

  async deleteAccount(email: string, password: string) {
    this.request = { email, password };
  }
}

describe("DeleteAccountPage", () => {
  it("모든 파괴적 확인이 끝나기 전에는 삭제를 막는다", () => {
    render(
      <DeleteAccountPage repository={new FakeAccountDeletionRepository()} />,
    );

    const button = screen.getByRole("button", {
      name: "내 계정과 서버 데이터 영구 삭제",
    });
    expect((button as HTMLButtonElement).disabled).toBe(true);

    fireEvent.change(screen.getByLabelText("이메일"), {
      target: { value: "qa@example.com" },
    });
    fireEvent.change(screen.getByLabelText("비밀번호"), {
      target: { value: "correct-password" },
    });
    fireEvent.change(screen.getByLabelText(/^확인 문구/), {
      target: { value: "삭제" },
    });
    fireEvent.click(
      screen.getByLabelText("삭제 대상과 복구 불가 안내를 확인했습니다."),
    );

    expect((button as HTMLButtonElement).disabled).toBe(true);
  });

  it("정확한 확인 뒤 계정 삭제를 한 번 요청하고 완료 상태를 보여준다", async () => {
    const repository = new FakeAccountDeletionRepository();
    render(<DeleteAccountPage repository={repository} />);

    fireEvent.change(screen.getByLabelText("이메일"), {
      target: { value: " qa@example.com " },
    });
    fireEvent.change(screen.getByLabelText("비밀번호"), {
      target: { value: "correct-password" },
    });
    fireEvent.change(screen.getByLabelText(/^확인 문구/), {
      target: { value: "계정 삭제" },
    });
    fireEvent.click(
      screen.getByLabelText("삭제 대상과 복구 불가 안내를 확인했습니다."),
    );
    fireEvent.click(
      screen.getByRole("button", { name: "내 계정과 서버 데이터 영구 삭제" }),
    );

    await waitFor(() =>
      expect(repository.request).toEqual({
        email: "qa@example.com",
        password: "correct-password",
      })
    );
    expect(await screen.findByText("계정과 서버 데이터를 삭제했어요"))
      .toBeTruthy();
  });
});

it("서버 삭제 후 기기 정리만 실패하면 삭제 완료와 정리 안내를 함께 표시한다", async () => {
  const { AccountDeletionError } = await import(
    "../features/account/accountDeletionRepository"
  );
  const repository: AccountDeletionRepository = {
    async deleteAccount() {
      throw new AccountDeletionError(
        "서버 계정은 삭제됐지만 브라우저 정보 정리가 필요해요.",
        true,
      );
    },
  };
  render(<DeleteAccountPage repository={repository} />);
  fireEvent.change(screen.getByLabelText("이메일"), {
    target: { value: "qa@example.com" },
  });
  fireEvent.change(screen.getByLabelText("비밀번호"), {
    target: { value: "test" },
  });
  fireEvent.change(screen.getByLabelText(/^확인 문구/), {
    target: { value: "계정 삭제" },
  });
  fireEvent.click(
    screen.getByLabelText("삭제 대상과 복구 불가 안내를 확인했습니다."),
  );
  fireEvent.click(
    screen.getByRole("button", { name: "내 계정과 서버 데이터 영구 삭제" }),
  );
  expect(await screen.findByText("계정과 서버 데이터를 삭제했어요"))
    .toBeTruthy();
  expect(screen.getByRole("alert").textContent).toContain("브라우저 정보 정리");
});
