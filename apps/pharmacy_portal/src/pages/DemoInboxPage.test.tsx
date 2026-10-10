// @vitest-environment jsdom
import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
import { afterEach, describe, expect, it } from "vitest";
import { DemoInboxPage } from "./DemoInboxPage";
import type {
  DemoRepository,
  DemoInquiry,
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
      ).toBe(false),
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
