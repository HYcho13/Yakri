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
import { PrintedInventoryImport } from "./PrintedInventoryImport";
import type { InventoryImageOcr } from "./inventoryImageOcr";
afterEach(() => {
  cleanup();
  vi.restoreAllMocks();
});
function host(recognize: InventoryImageOcr) {
  const prepare = vi.fn(async (_text: string, _name: string) => {}),
    change = vi.fn(),
    busy = vi.fn();
  const view = render(
    <PrintedInventoryImport
      disabled={false}
      recognize={recognize}
      onPrepare={prepare}
      onDraftChange={change}
      onBusyChange={busy}
    />,
  );
  fireEvent.click(screen.getByText("인쇄 재고표 사진으로 가져오기"));
  return { prepare, change, busy, ...view };
}
function select() {
  fireEvent.change(screen.getByLabelText("재고표 이미지 선택"), {
    target: {
      files: [new File(["fake"], "재고표.png", { type: "image/png" })],
    },
  });
}
it("keeps OCR as an editable draft and prepares only after explicit review", async () => {
  const { prepare } = host(async () => "001 시험약 10 정");
  select();
  await screen.findByRole("region", { name: "재고표 인식 초안" });
  expect(prepare).not.toHaveBeenCalled();
  expect((screen.getByLabelText("1행 재고기준시각") as HTMLInputElement).value)
    .toBe("");
  const confirm = screen.getByRole("button", { name: "확인한 초안 검증하기" });
  expect((confirm as HTMLButtonElement).disabled).toBe(true);
  fireEvent.change(screen.getByLabelText("1행 재고기준시각"), {
    target: { value: "2026-11-17T12:30:00+09:00" },
  });
  fireEvent.click(screen.getByRole("checkbox"));
  fireEvent.click(confirm);
  await waitFor(() => expect(prepare).toHaveBeenCalledTimes(1));
  expect(prepare.mock.calls[0][0]).toContain(
    '"001","시험약","10","정","2026-11-17T12:30:00+09:00"',
  );
  fireEvent.change(screen.getByLabelText("1행 재고수량"), {
    target: { value: "20" },
  });
  expect((screen.getByRole("checkbox") as HTMLInputElement).checked).toBe(
    false,
  );
  expect((confirm as HTMLButtonElement).disabled).toBe(true);
});
it("allows manual completion when no rows can be safely extracted", async () => {
  host(async () => "Stock card: Paracetamol 500mg");
  select();
  await screen.findByText(/표의 열을 구분하지 못했어요/);
  expect((screen.getByLabelText("1행 약품코드") as HTMLInputElement).value)
    .toBe("");
  fireEvent.click(screen.getByText("재고 행 직접 추가"));
  expect(screen.getByLabelText("2행 약품명")).toBeTruthy();
  fireEvent.click(screen.getByText("1행 삭제"));
  expect(screen.queryByLabelText("2행 약품명")).toBeNull();
});
it("cancels recognition and ignores late results without preparing data", async () => {
  let release!: (text: string) => void;
  const recognize = vi.fn((_file: File, _options: { signal: AbortSignal }) =>
    new Promise<string>((resolve) => {
      release = resolve;
    })
  );
  const { prepare, busy } = host(recognize);
  select();
  fireEvent.click(screen.getByText("인식 취소"));
  expect(recognize.mock.calls[0][1].signal.aborted).toBe(true);
  await act(async () => release("001 시험약 10 정"));
  expect(screen.queryByRole("region", { name: "재고표 인식 초안" })).toBeNull();
  expect(prepare).not.toHaveBeenCalled();
  expect(busy).toHaveBeenLastCalledWith(false);
});
it("shows recoverable OCR errors and stops the worker on unmount", async () => {
  const { unmount } = host(async () => {
    throw Error("잘린 이미지예요");
  });
  select();
  await screen.findByRole("alert");
  expect(screen.getByText("잘린 이미지예요")).toBeTruthy();
  unmount();
});

it("shows an ephemeral original image and revokes its object URL when the draft is cleared", async () => {
  vi.spyOn(URL, "createObjectURL").mockReturnValue("blob:inventory-original");
  const revoke = vi.spyOn(URL, "revokeObjectURL").mockImplementation(() => {});
  host(async () => "001 시험약 10 정");
  select();
  await screen.findByRole("region", { name: "재고표 인식 초안" });
  expect(screen.getByAltText("선택한 재고표 원본").getAttribute("src")).toBe(
    "blob:inventory-original",
  );
  fireEvent.click(screen.getByText("초안 지우기"));
  expect(revoke).toHaveBeenCalledWith("blob:inventory-original");
  expect(screen.queryByAltText("선택한 재고표 원본")).toBeNull();
});
