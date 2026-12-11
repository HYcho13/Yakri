// @vitest-environment jsdom
import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { ProjectInquiryPanel } from "./ProjectInquiryPanel";
import type { ProjectPharmacyRepository } from "./projectPharmacyRepository";
import type { DemoInquiry } from "../demo/demoRepository";
import { ProjectClaimsPanel } from "../admin/ProjectClaimsPanel";
afterEach(cleanup);
const medicine = {
  productCode: "official-code",
  displayName: "공식 약품",
  ingredientName: null,
  dosageForm: null,
  strength: null,
  manufacturer: null,
};
const row: DemoInquiry = {
  id: "saved-id",
  pharmacy_name: "자유 이름 약국",
  medicine_items: [{ displayName: "공식 약품" }],
  status: "queued",
  created_at: new Date().toISOString(),
  expires_at: "2099-01-01T00:00:00Z",
  received_at: null,
};
class Fake implements ProjectPharmacyRepository {
  target = "";
  fail = false;
  connected = "";
  async list() {
    return [{ pharmacy_id: "custom-pharmacy", display_name: "자유 이름 약국" }];
  }
  async send(id: string) {
    this.target = id;
    if (this.fail) throw new Error("전송 실패");
    return row;
  }
  async fetch() {
    return {
      ...row,
      status: "responded" as const,
      response_items: [{ displayName: "공식 약품", status: "available" }],
      responded_at: new Date().toISOString(),
      response_expires_at: "2099-01-01T00:00:00Z",
      response_origin: "staff_manual" as const,
    };
  }
  async cancel() {
    return { ...row, status: "cancelled" as const };
  }
  async claims() {
    return [
      {
        id: "custom-claim",
        pharmacy_name: "자유 이름 약국",
        pharmacy_id: this.connected ? "custom-pharmacy" : null,
      },
    ];
  }
  async connect(id: string) {
    this.connected = id;
  }
}
it("saves the selected pharmacy before receipt and fetches the staff response", async () => {
  const repo = new Fake();
  render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
  fireEvent.click(await screen.findByText("선택한 약국에 문의 보내기"));
  expect(
    await screen.findByText("문의 접수 완료 · 담당자 확인 대기"),
  ).toBeTruthy();
  expect(repo.target).toBe("custom-pharmacy");
  fireEvent.click(screen.getByText("상태 다시 확인"));
  expect(await screen.findByText("담당자가 응답했어요")).toBeTruthy();
  expect(screen.getByText("약국 직접 응답")).toBeTruthy();
  expect(screen.getByText("공식 약품 · 원처방약 보유 응답")).toBeTruthy();
});
it("failed sends do not claim success and can be retried", async () => {
  const repo = new Fake();
  repo.fail = true;
  render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
  fireEvent.click(await screen.findByText("선택한 약국에 문의 보내기"));
  await screen.findByText("전송 실패");
  expect(screen.queryByText("문의 접수 완료 · 담당자 확인 대기")).toBeNull();
  repo.fail = false;
  fireEvent.click(screen.getByText("선택한 약국에 문의 보내기"));
  expect(
    await screen.findByText("문의 접수 완료 · 담당자 확인 대기"),
  ).toBeTruthy();
});
it("operator connects an arbitrary claim and refreshes the actual connection", async () => {
  const repo = new Fake();
  render(<ProjectClaimsPanel repository={repo} />);
  await screen.findByText("검토 완료 · 승인");
  expect(
    (screen.getByText("검토 완료 · 승인") as HTMLButtonElement).disabled,
  ).toBe(true);
  fireEvent.click(screen.getByRole("checkbox"));
  fireEvent.click(screen.getByText("검토 완료 · 승인"));
  await waitFor(() => expect(repo.connected).toBe("custom-claim"));
  expect(await screen.findByText("프로젝트 승인 완료")).toBeTruthy();
});

it("Cancels a queued project inquiry once and removes the cancel action", async () => {
  const repo = new Fake();
  const cancel = vi.spyOn(repo, "cancel");
  render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
  fireEvent.click(await screen.findByText("선택한 약국에 문의 보내기"));
  const button = await screen.findByText("문의 취소");
  fireEvent.click(button);
  fireEvent.click(button);
  await screen.findByText("문의가 취소되었어요");
  expect(cancel).toHaveBeenCalledOnce();
  expect(screen.queryByText("문의 취소")).toBeNull();
});
it("Fetches current state when staff receipt wins the cancellation race", async () => {
  const repo = new Fake();
  repo.cancel = async () => {
    throw new Error("담당자가 먼저 수신했어요.");
  };
  repo.fetch = async () => ({ ...row, status: "received" as const }) as any;
  render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
  fireEvent.click(await screen.findByText("선택한 약국에 문의 보내기"));
  fireEvent.click(await screen.findByText("문의 취소"));
  await screen.findByText("담당자가 문의를 확인했어요");
  await screen.findByText("담당자가 먼저 수신했어요.");
  expect(screen.queryByText("문의 취소")).toBeNull();
});

it("requires explicit duplicate-risk acknowledgement to clear unresolved requests", async () => {
  const repo = new Fake() as Fake & { clearUnresolved: () => Promise<void> };
  repo.clearUnresolved = vi.fn(async () => {});
  render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
  fireEvent.click(await screen.findByText("이전 미확인 요청 관리"));
  expect(screen.getByText(/중복될 수 있어요/)).toBeTruthy();
  const clear = screen.getByText(
    "이전 미확인 요청 지우기",
  ) as HTMLButtonElement;
  expect(clear.disabled).toBe(true);
  fireEvent.click(screen.getByRole("checkbox"));
  expect(clear.disabled).toBe(false);
  fireEvent.click(clear);
  await waitFor(() => expect(repo.clearUnresolved).toHaveBeenCalledOnce());
});

it("acknowledges only after the visible receipt has passed two animation frames", async () => {
  const frames: FrameRequestCallback[] = [];
  const raf = vi.spyOn(window, "requestAnimationFrame").mockImplementation(
    (fn) => {
      frames.push(fn);
      return frames.length;
    },
  );
  const cancel = vi.spyOn(window, "cancelAnimationFrame").mockImplementation(
    () => {},
  );
  let visibility = "hidden";
  Object.defineProperty(document, "visibilityState", {
    configurable: true,
    get: () => visibility,
  });
  const repo = new Fake() as Fake & {
    acknowledge: (id: string) => Promise<void>;
  };
  repo.acknowledge = vi.fn(async () => {});
  try {
    render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
    const sendButton = await screen.findByText("선택한 약국에 문의 보내기");
    await act(async () => {
      fireEvent.click(sendButton);
    });
    await screen.findByText("문의 접수 완료 · 담당자 확인 대기");
    expect(repo.acknowledge).not.toHaveBeenCalled();
    visibility = "visible";
    fireEvent(document, new Event("visibilitychange"));
    expect(frames).toHaveLength(1);
    act(() => {
      frames.shift()!(0);
    });
    expect(repo.acknowledge).not.toHaveBeenCalled();
    act(() => {
      frames.shift()!(0);
    });
    await waitFor(() =>
      expect(repo.acknowledge).toHaveBeenCalledWith("saved-id", null)
    );
  } finally {
    cleanup();
    delete (document as unknown as Record<string, unknown>).visibilityState;
    raf.mockRestore();
    cancel.mockRestore();
  }
});

it("clears the old receipt and ignores a late send when the account changes", async () => {
  let identity: ((id: string | null) => void) | undefined;
  let finish: ((value: DemoInquiry) => void) | undefined;
  const repo = new Fake() as Fake & {
    watchIdentity: (cb: (id: string | null) => void) => () => void;
  };
  repo.watchIdentity = (cb) => {
    identity = cb;
    cb("owner-a");
    return () => {};
  };
  repo.send = () =>
    new Promise<DemoInquiry>((resolve) => {
      finish = resolve;
    });
  render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
  fireEvent.click(await screen.findByText("선택한 약국에 문의 보내기"));
  expect(finish).toBeDefined();
  act(() => identity!("owner-b"));
  await act(async () => {
    finish!(row);
    await Promise.resolve();
  });
  expect(screen.queryByText("문의 접수 완료 · 담당자 확인 대기")).toBeNull();
  expect(screen.queryByText(/문의 번호/)).toBeNull();
});

it("clears an already displayed receipt as soon as the account changes", async () => {
  let identity: ((id: string | null) => void) | undefined;
  const repo = new Fake() as Fake & {
    watchIdentity: (cb: (id: string | null) => void) => () => void;
  };
  repo.watchIdentity = (cb) => {
    identity = cb;
    cb("owner-a");
    return () => {};
  };
  render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
  fireEvent.click(await screen.findByText("선택한 약국에 문의 보내기"));
  await screen.findByText("문의 접수 완료 · 담당자 확인 대기");
  act(() => identity!("owner-b"));
  expect(screen.queryByText("문의 접수 완료 · 담당자 확인 대기")).toBeNull();
  expect(screen.queryByText(/문의 번호/)).toBeNull();
});

it("keeps receipt visible and warns when local retry cleanup fails", async () => {
  const repo: ProjectPharmacyRepository = new Fake();
  repo.acknowledge = vi.fn().mockRejectedValue(new Error("storage blocked"));
  render(<ProjectInquiryPanel repository={repo} medicine={medicine} />);
  fireEvent.click(await screen.findByText("선택한 약국에 문의 보내기"));
  expect(await screen.findByText("문의 접수 완료 · 담당자 확인 대기"))
    .toBeTruthy();
  expect(
    await screen.findByText(
      /문의는 접수됐지만 브라우저의 재시도 정보를 정리하지 못했어요/,
    ),
  ).toBeTruthy();
});
