// @vitest-environment jsdom
import {
  cleanup,
  act,
  within,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { StaffWorkspacePage } from "./StaffWorkspacePage";
import type {
  StaffWorkspaceRepository,
  ResponseStatus,
  StaffRegistration,
  StaffRegistrationDraft,
} from "../features/pharmacy/staffWorkspaceRepository";
import { StaffWorkspaceAccessError } from "../features/pharmacy/staffWorkspaceRepository";
import type { DemoInquiry } from "../features/demo/demoRepository";
afterEach(cleanup);
class FakeStaff implements StaffWorkspaceRepository {
  approved = true;
  async verifyBusiness() {
    return new Date(Date.now() + 3_600_000).toISOString();
  }
  async uploadEvidence(_file: File, kind: string) {
    return `owner/${kind}.png`;
  }
  authListener: (email: string | null) => void = () => {};
  watchAuth(listener: (email: string | null) => void) {
    this.authListener = listener;
    return () => {
      this.authListener = () => {};
    };
  }
  pendingInquiries: Promise<DemoInquiry[]> | null = null;
  privilegeDenied = false;
  request: StaffRegistration | null = null;
  registrations = 0;
  signups = 0;
  accepted = true;
  async signUp() {
    this.signups++;
    return "verify-email" as const;
  }
  async resendConfirmation() {}
  async registration() {
    return this.request;
  }
  async hasRequiredAgreements() {
    return this.accepted;
  }
  async acceptRequiredAgreements() {
    this.accepted = true;
  }
  legalUrl() {
    return "#/legal/privacy";
  }
  async submitRegistration(d: StaffRegistrationDraft) {
    if (!d.consent) throw new Error("consent required");
    this.registrations++;
    this.request = {
      pharmacy_name: d.pharmacyName,
      address: d.address,
      credential_kind: d.credentialKind,
      credential_last4: d.credentialNumber.slice(-4),
      status: "pending",
      evidence_complete: true,
      created_at: "2026-10-08",
    };
  }
  signed = true;
  fail = false;
  reads = 0;
  sent: ResponseStatus[] = [];
  row: DemoInquiry = {
    id: "inquiry-one",
    pharmacy_name: "선택 약국",
    medicine_items: [{ displayName: "약 A" }, { displayName: "약 B" }],
    status: "queued",
    created_at: "2026-10-06T00:00:00Z",
    expires_at: "2099-01-01T00:00:00Z",
    received_at: null,
  };
  async email() {
    return this.signed ? "staff@example.test" : null;
  }
  async signIn() {
    this.signed = true;
  }
  async signOut() {
    this.signed = false;
    this.authListener(null);
  }
  async allowed() {
    return this.approved;
  }
  async pharmacies() {
    this.reads++;
    if (this.privilegeDenied) throw new StaffWorkspaceAccessError();
    return [
      { pharmacy_id: "clinic", display_name: "선택 약국", pending_count: 1 },
    ];
  }
  async inquiries() {
    return this.pendingInquiries ?? [this.row];
  }
  async receive() {
    this.row = { ...this.row, status: "received" };
  }
  async respond(_id: string, statuses: ResponseStatus[]) {
    if (this.fail) throw new Error("응답 저장 실패");
    this.sent = statuses;
    this.row = { ...this.row, status: "responded" };
  }
}
it("Unapproved account cannot read inquiries, including after login", async () => {
  const fake = new FakeStaff();
  fake.signed = false;
  fake.approved = false;
  render(<StaffWorkspacePage repository={fake} />);
  await screen.findByRole("button", { name: "약국 담당자 로그인" });
  fireEvent.change(screen.getByLabelText("담당자 이메일"), {
    target: { value: "staff@example.test" },
  });
  fireEvent.change(screen.getByLabelText("비밀번호"), {
    target: { value: "test-password" },
  });
  fireEvent.submit(
    screen.getByRole("button", { name: "약국 담당자 로그인" }).closest("form")!,
  );
  await screen.findByText("담당자 확인이 필요합니다");
  expect(fake.reads).toBe(0);
  expect(screen.queryByRole("alert")).toBeNull();
});
it("Requires all medicine responses and persists error or success", async () => {
  const fake = new FakeStaff();
  render(<StaffWorkspacePage repository={fake} />);
  await screen.findByLabelText("약 A 상태");
  const send = screen.getByText("사용자에게 응답 보내기") as HTMLButtonElement;
  expect(send.disabled).toBe(true);
  fireEvent.click(
    within(screen.getByRole("group", { name: "약 A 상태" })).getByRole(
      "button",
      { name: "확인됨" },
    ),
  );
  expect(send.disabled).toBe(true);
  fireEvent.click(
    within(screen.getByRole("group", { name: "약 B 상태" })).getByRole(
      "button",
      { name: "추가 확인 필요" },
    ),
  );
  expect(send.disabled).toBe(false);
  fake.fail = true;
  fireEvent.click(send);
  await screen.findByText("응답 저장 실패");
  fake.fail = false;
  fireEvent.click(send);
  await screen.findByText("사용자에게 응답을 보냈어요.");
  expect(fake.sent).toEqual(["available", "checking"]);
  fireEvent.click(screen.getByText("로그아웃"));
  await screen.findByRole("button", { name: "약국 담당자 로그인" });
  expect(screen.queryByRole("alert")).toBeNull();
});
it("Does not submit expired or cancelled inquiries", async () => {
  const fake = new FakeStaff();
  fake.row.status = "cancelled";
  render(<StaffWorkspacePage repository={fake} />);
  await screen.findByText("취소된 문의");
  expect(screen.queryByText("사용자에게 응답 보내기")).toBeNull();
  expect(
    (
      within(screen.getByRole("group", { name: "약 A 상태" })).getByRole(
        "button",
        { name: "확인됨" },
      ) as HTMLButtonElement
    ).disabled,
  ).toBe(true);
});
it("Acknowledges receipt and refreshes the inquiry", async () => {
  const fake = new FakeStaff();
  render(<StaffWorkspacePage repository={fake} />);
  await screen.findByText("문의 수신 확인");
  fireEvent.click(screen.getByText("문의 수신 확인"));
  await waitFor(() => expect(screen.queryByText("문의 수신 확인")).toBeNull());
});

it("Staff signup requires explicit agreements and waits for email confirmation", async () => {
  const fake = new FakeStaff();
  fake.signed = false;
  fake.approved = false;
  render(<StaffWorkspacePage repository={fake} initialMode="signup" />);
  await screen.findByRole("heading", { name: "약국 담당자 회원가입" });
  const button = screen.getByRole("button", {
    name: "담당자 계정 만들기",
  }) as HTMLButtonElement;
  expect(button.disabled).toBe(true);
  fireEvent.change(screen.getByLabelText("담당자 이메일"), {
    target: { value: "staff@example.test" },
  });
  fireEvent.change(screen.getByLabelText("비밀번호"), {
    target: { value: "test-only-password" },
  });
  fireEvent.click(screen.getByLabelText(/서비스 이용약관/));
  fireEvent.click(screen.getByLabelText(/개인정보 처리방침/));
  fireEvent.submit(button.closest("form")!);
  await screen.findByText(/최신 메일의 링크를 열면 약국 정보 등록/);
  expect(fake.signups).toBe(1);
  expect(fake.reads).toBe(0);
  expect(screen.queryByLabelText("약국명")).toBeNull();
});
it("Proof requires separate consent, clears raw number, and remains pending without inquiry access", async () => {
  const fake = new FakeStaff();
  fake.approved = false;
  render(<StaffWorkspacePage repository={fake} />);
  await screen.findByLabelText("약국명");
  fireEvent.change(screen.getByLabelText("약국명"), {
    target: { value: "검증용 약국" },
  });
  fireEvent.change(screen.getByLabelText("약국 주소"), {
    target: { value: "검증용 주소" },
  });
  fireEvent.change(screen.getByLabelText("약사면허 번호"), {
    target: { value: "0000-1234" },
  });
  const button = screen.getByRole("button", {
    name: "약국 담당자 등록 신청",
  }) as HTMLButtonElement;
  expect(button.disabled).toBe(true);
  fireEvent.submit(button.closest("form")!);
  expect(fake.registrations).toBe(0);
  fireEvent.change(screen.getByLabelText("사업자등록번호"), {
    target: { value: "1234567890" },
  });
  fireEvent.change(screen.getByLabelText("대표자명"), {
    target: { value: "검토 대표자" },
  });
  fireEvent.change(screen.getByLabelText("개업일자"), {
    target: { value: "2020-01-01" },
  });
  fireEvent.change(screen.getByLabelText("면허에 기재된 이름"), {
    target: { value: "검토 약사" },
  });
  fireEvent.click(screen.getByLabelText(/국세청 조회/));
  fireEvent.click(screen.getByRole("button", { name: "공식 사업자 확인" }));
  await screen.findByText(/사업자 확인 완료/);
  fireEvent.change(screen.getByLabelText("면허 증빙"), {
    target: {
      files: [new File(["mock"], "license.png", { type: "image/png" })],
    },
  });
  fireEvent.change(screen.getByLabelText("약국 소속 자료"), {
    target: {
      files: [new File(["mock"], "affiliation.png", { type: "image/png" })],
    },
  });
  fireEvent.change(screen.getByLabelText("연락처"), {
    target: { value: "01000000000" },
  });
  fireEvent.click(screen.getByLabelText(/이름·연락처/));
  fireEvent.submit(button.closest("form")!);
  await screen.findByText("약국 담당자 신청 검토 중");
  expect(fake.registrations).toBe(1);
  expect(fake.reads).toBe(0);
  expect(screen.getByText("면허 번호: ••••1234")).toBeTruthy();
  expect(screen.queryByLabelText("약사면허 번호")).toBeNull();
  expect(screen.queryByText("0000-1234")).toBeNull();
});
it("Authenticated registration still requires persisted service agreements", async () => {
  const fake = new FakeStaff();
  fake.approved = false;
  fake.accepted = false;
  render(<StaffWorkspacePage repository={fake} />);
  await screen.findByText("약국 정보 등록 전에 필수 약관을 확인해 주세요.");
  expect(screen.queryByLabelText("약국명")).toBeNull();
  fireEvent.click(screen.getByLabelText(/서비스 이용약관/));
  fireEvent.click(screen.getByLabelText(/개인정보 처리방침/));
  fireEvent.click(
    screen.getByRole("button", { name: "동의하고 약국 정보 등록" }),
  );
  await screen.findByLabelText("약국명");
  expect(fake.reads).toBe(0);
});

it("Server approval must still exist immediately before responding", async () => {
  const fake = new FakeStaff();
  render(<StaffWorkspacePage repository={fake} />);
  await screen.findByRole("group", { name: "약 A 상태" });
  fireEvent.click(
    within(screen.getByRole("group", { name: "약 A 상태" })).getByRole(
      "button",
      { name: "확인됨" },
    ),
  );
  fireEvent.click(
    within(screen.getByRole("group", { name: "약 B 상태" })).getByRole(
      "button",
      { name: "확인되지 않음" },
    ),
  );
  fake.approved = false;
  fireEvent.click(
    screen.getByRole("button", { name: "사용자에게 응답 보내기" }),
  );
  await screen.findByText("담당자 확인이 필요합니다");
  expect(fake.sent).toEqual([]);
  expect(screen.queryByRole("group", { name: "약 A 상태" })).toBeNull();
});
it("A cross-tab signout clears data and discards an old in-flight inquiry response", async () => {
  const fake = new FakeStaff();
  let resolve!: (rows: DemoInquiry[]) => void;
  fake.pendingInquiries = new Promise((r) => {
    resolve = r;
  });
  render(<StaffWorkspacePage repository={fake} />);
  await waitFor(() => expect(fake.reads).toBe(1));
  await act(async () => {
    fake.signed = false;
    fake.authListener(null);
  });
  await act(async () => resolve([fake.row]));
  expect(screen.queryByText("약 A")).toBeNull();
  expect(
    screen.queryByRole("button", { name: "사용자에게 응답 보내기" }),
  ).toBeNull();
  expect(
    screen.getByRole("button", { name: "약국 담당자 로그인" }),
  ).toBeTruthy();
});
it("Permission denial while refreshing removes the protected workspace", async () => {
  const fake = new FakeStaff();
  render(<StaffWorkspacePage repository={fake} />);
  await screen.findByRole("group", { name: "약 A 상태" });
  fake.privilegeDenied = true;
  fireEvent.click(screen.getByRole("button", { name: "문의함 새로고침" }));
  await screen.findByText("담당자 확인이 필요합니다");
  expect(screen.queryByRole("group", { name: "약 A 상태" })).toBeNull();
});
it("A rapid double submit sends one manually selected all-item response", async () => {
  const fake = new FakeStaff();
  const respond = vi.spyOn(fake, "respond");
  render(<StaffWorkspacePage repository={fake} />);
  await screen.findByRole("group", { name: "약 A 상태" });
  fireEvent.click(
    within(screen.getByRole("group", { name: "약 A 상태" })).getByRole(
      "button",
      { name: "확인됨" },
    ),
  );
  fireEvent.click(
    within(screen.getByRole("group", { name: "약 B 상태" })).getByRole(
      "button",
      { name: "추가 확인 필요" },
    ),
  );
  const send = screen.getByRole("button", { name: "사용자에게 응답 보내기" });
  fireEvent.click(send);
  fireEvent.click(send);
  await waitFor(() => expect(respond).toHaveBeenCalledOnce());
  expect(fake.sent).toEqual(["available", "checking"]);
});

it("Restores persisted response choices and keeps completed inquiries read-only after refresh", async () => {
  const fake = new FakeStaff();
  fake.row = {
    ...fake.row,
    status: "responded",
    response_items: [
      { displayName: "약 A", status: "available" },
      { displayName: "약 B", status: "checking" },
    ],
  };
  render(<StaffWorkspacePage repository={fake} />);
  const a = await screen.findByRole("group", { name: "약 A 상태" });
  expect(
    within(a)
      .getByRole("button", { name: "확인됨" })
      .getAttribute("aria-pressed"),
  ).toBe("true");
  expect(
    (within(a).getByRole("button", { name: "확인됨" }) as HTMLButtonElement)
      .disabled,
  ).toBe(true);
  expect(screen.getByText("저장된 응답 2/2개 · 응답 완료")).toBeTruthy();
  expect(screen.queryByText("사용자에게 응답 보내기")).toBeNull();
  fireEvent.click(screen.getByText("문의함 새로고침"));
  await waitFor(() =>
    expect(
      within(screen.getByRole("group", { name: "약 B 상태" }))
        .getByRole("button", { name: "추가 확인 필요" })
        .getAttribute("aria-pressed"),
    ).toBe("true"),
  );
});
