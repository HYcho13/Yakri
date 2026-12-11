// @vitest-environment jsdom
import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
import { afterEach, describe, expect, it, vi } from "vitest";
import { DemoInboxPage } from "./DemoInboxPage";
import type {
  DemoInquiry,
  DemoRepository,
} from "../features/demo/demoRepository";
afterEach(cleanup);
class FakeDemo implements DemoRepository {
  signed = true;
  fail = false;
  authListener = () => {};
  pending: Promise<DemoInquiry[]> | null = null;
  rows: DemoInquiry[] = [
    {
      id: "one",
      pharmacy_name: "시연 약국",
      medicine_items: [{ displayName: "시연 약품" }],
      status: "queued",
      created_at: "2026-10-06T00:00:00Z",
      expires_at: "2099-10-06T00:00:00Z",
      received_at: null,
    },
  ];
  watchAuth(listener: () => void) {
    this.authListener = listener;
    return () => {
      this.authListener = () => {};
    };
  }
  async signedIn() {
    return this.signed;
  }
  async signIn() {
    this.signed = true;
  }
  async list() {
    if (this.fail) throw new Error("offline");
    return this.pending ?? [...this.rows];
  }
  async cancel(id: string) {
    const row = this.rows.find((row) => row.id === id)!;
    row.status = "cancelled";
    return { ...row };
  }
}
describe("Owner inquiry status", () => {
  it("Only reads status and never offers receipt or response controls", async () => {
    const fake = new FakeDemo();
    render(<DemoInboxPage repository={fake} />);
    await screen.findByText("시연 약국");
    expect(screen.queryByRole("button", { name: "수신 확인" })).toBeNull();
    expect(
      screen.queryByRole("button", { name: "사용자에게 응답 보내기" }),
    ).toBeNull();
    expect(
      screen
        .getByRole("link", { name: "약국 전화·위치 확인" })
        .getAttribute("href"),
    ).toContain(encodeURIComponent("시연 약국"));
  });
  it("Requires sign in and exposes a readable refresh failure", async () => {
    const fake = new FakeDemo();
    fake.signed = false;
    render(<DemoInboxPage repository={fake} />);
    await waitFor(() =>
      expect(
        (
          screen.getByRole("button", {
            name: "내 문의 로그인",
          }) as HTMLButtonElement
        ).disabled,
      ).toBe(false)
    );
    fireEvent.change(screen.getByLabelText("이메일"), {
      target: { value: "test@example.test" },
    });
    fireEvent.change(screen.getByLabelText("비밀번호"), {
      target: { value: "test-only" },
    });
    fireEvent.submit(
      screen.getByRole("button", { name: "내 문의 로그인" }).closest("form")!,
    );
    await screen.findByText("시연 약국");
    fake.fail = true;
    fireEvent.click(screen.getByRole("button", { name: "내 문의 새로고침" }));
    await screen.findByText(
      "내 문의 상태를 확인하지 못했어요. 다시 시도해 주세요.",
    );
  });
  it("An expired or unverified response never looks current", async () => {
    const fake = new FakeDemo();
    fake.rows[0] = {
      ...fake.rows[0],
      status: "responded",
      response_items: [{ displayName: "시연 약품", status: "available" }],
    };
    render(<DemoInboxPage repository={fake} />);
    await screen.findByText("시연 약국");
    expect(screen.getByText("시연 약품 · 유효정보 확인 필요")).toBeTruthy();
    expect(screen.queryByText("시연 약품 · 확인됨")).toBeNull();
  });
  it("Discards an old account response after auth changes", async () => {
    const fake = new FakeDemo();
    let resolve!: (rows: DemoInquiry[]) => void;
    fake.pending = new Promise((r) => {
      resolve = r;
    });
    render(<DemoInboxPage repository={fake} />);
    await act(async () => {
      fake.signed = false;
      fake.authListener();
    });
    await act(async () => resolve(fake.rows));
    expect(screen.queryByText("시연 약국")).toBeNull();
  });
});

it("Cancels queued inquiries once, refreshes the owner state and hides cancellation after receipt", async () => {
  const fake = new FakeDemo();
  const cancel = vi.spyOn(fake, "cancel");
  render(<DemoInboxPage repository={fake} />);
  const button = await screen.findByRole("button", { name: "문의 취소" });
  fireEvent.click(button);
  fireEvent.click(button);
  await screen.findByText("취소된 문의");
  expect(cancel).toHaveBeenCalledOnce();
  expect(screen.queryByText("문의 취소")).toBeNull();
  fake.rows[0].status = "received";
  fireEvent.click(screen.getByText("내 문의 새로고침"));
  await screen.findByText("미응답");
  expect(screen.queryByText("문의 취소")).toBeNull();
});
it("Refreshes a staff-receipt race without falsely reporting cancellation", async () => {
  const fake = new FakeDemo();
  fake.cancel = async () => {
    fake.rows[0].status = "received";
    throw new Error("담당자 수신으로 취소하지 못했어요.");
  };
  render(<DemoInboxPage repository={fake} />);
  fireEvent.click(await screen.findByText("문의 취소"));
  await screen.findByText("미응답");
  await screen.findByText("담당자 수신으로 취소하지 못했어요.");
  expect(screen.queryByText("취소된 문의")).toBeNull();
});
it("Displays the response expiry alongside its response time", async () => {
  const fake = new FakeDemo();
  fake.rows[0] = {
    ...fake.rows[0],
    status: "responded",
    responded_at: "2026-10-11T06:00:00Z",
    response_origin: "staff_manual",
    response_expires_at: "2099-10-11T06:10:00Z",
  };
  render(<DemoInboxPage repository={fake} />);
  expect(await screen.findByText(/응답 유효 시각:/)).toBeTruthy();
  expect(screen.getByText("약국 직접 응답")).toBeTruthy();
  expect(screen.queryByText("문의 취소")).toBeNull();
});

it("완전한 품목별 응답은 약품명을 반복하지 않고 문의 번호는 펼쳐 볼 수 있다", async () => {
  const fake = new FakeDemo();
  fake.rows[0] = {
    ...fake.rows[0],
    status: "responded",
    response_expires_at: "2099-10-06T00:00:00Z",
    response_items: [{ displayName: "시연 약품", status: "available" }],
  };
  render(<DemoInboxPage repository={fake} />);
  await screen.findByText("시연 약국");
  expect(screen.getAllByText(/시연 약품/)).toHaveLength(1);
  expect(screen.getByText("응답 도착")).toBeTruthy();
  const summary = screen.getByText("문의 번호 확인");
  const details = summary.closest("details")!;
  expect(details.open).toBe(false);
  fireEvent.click(summary);
  expect(details.open).toBe(true);
  expect(screen.getByText("문의 번호: one")).toBeTruthy();
});

it("부분 응답에서는 빠진 약품명도 문의 목록에 유지한다", async () => {
  const fake = new FakeDemo();
  fake.rows[0] = {
    ...fake.rows[0],
    status: "responded",
    medicine_items: [{ displayName: "첫 품목" }, { displayName: "둘째 품목" }],
    response_expires_at: "2099-10-06T00:00:00Z",
    response_items: [{ displayName: "첫 품목", status: "available" }],
  };
  render(<DemoInboxPage repository={fake} />);
  expect(await screen.findByText("둘째 품목")).toBeTruthy();
  expect(screen.getByText("첫 품목 · 원처방약 보유 응답")).toBeTruthy();
});
