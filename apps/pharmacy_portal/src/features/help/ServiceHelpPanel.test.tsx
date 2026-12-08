// @vitest-environment jsdom
import { StrictMode, useState } from "react";
import {
  act,
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
  within,
} from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { ServiceHelpPanel } from "./ServiceHelpPanel";
import { findServiceHelpTopic, serviceHelpTopics } from "./serviceHelpContent";
afterEach(() => {
  cleanup();
  vi.useRealTimers();
  vi.unstubAllGlobals();
  window.history.replaceState(null, "", "/");
});
function Host() {
  const [open, setOpen] = useState(false);
  return (
    <>
      <button onClick={() => setOpen(true)}>도움말 열기</button>
      <ServiceHelpPanel open={open} onClose={() => setOpen(false)} />
    </>
  );
}
it("does not render or capture focus while closed", () => {
  render(<ServiceHelpPanel open={false} onClose={vi.fn()} />);
  expect(screen.queryByRole("dialog")).toBeNull();
  expect(document.body.style.overflow).not.toBe("hidden");
});
it("focuses the close control, handles Escape and restores prior focus and overflow", async () => {
  document.body.style.overflow = "clip";
  render(
    <StrictMode>
      <Host />
    </StrictMode>,
  );
  const trigger = screen.getByText("도움말 열기");
  trigger.focus();
  fireEvent.click(trigger);
  expect(screen.getByRole("dialog", { name: "서비스 이용 도움말" }))
    .toBeTruthy();
  expect(document.activeElement).toBe(
    screen.getByRole("button", { name: "도움말 닫기" }),
  );
  expect(document.body.style.overflow).toBe("hidden");
  fireEvent.keyDown(document, { key: "Escape" });
  await waitFor(() => expect(screen.queryByRole("dialog")).toBeNull());
  expect(document.activeElement).toBe(trigger);
  expect(document.body.style.overflow).toBe("clip");
  document.body.style.overflow = "";
});
it("keeps Tab and Shift+Tab inside the modal", () => {
  render(<ServiceHelpPanel open onClose={vi.fn()} />);
  const dialog = screen.getByRole("dialog");
  const buttons = within(dialog).getAllByRole<HTMLButtonElement>("button")
    .filter((button) => !button.disabled);
  const first = buttons[0], last = buttons.at(-1)!;
  first.focus();
  fireEvent.keyDown(document, { key: "Tab", shiftKey: true });
  expect(document.activeElement).toBe(last);
  fireEvent.keyDown(document, { key: "Tab" });
  expect(document.activeElement).toBe(first);
});
it("shows a selected service answer without a prescription upload", () => {
  render(<ServiceHelpPanel open onClose={vi.fn()} />);
  fireEvent.click(
    screen.getByRole("button", { name: "약품은 어떻게 검색하나요?" }),
  );
  const log = screen.getByRole("log", { name: "선택한 질문과 안내" });
  expect(within(log).getByText(/기준정보에 표시된 제품명·함량·제형/))
    .toBeTruthy();
  expect(screen.getByRole("textbox")).toBeTruthy();
  expect(screen.getByText(/개인정보·처방전 원문은 입력하지 마세요/))
    .toBeTruthy();
});
it("adds one visible exchange per choice under StrictMode", () => {
  render(
    <StrictMode>
      <ServiceHelpPanel open onClose={vi.fn()} />
    </StrictMode>,
  );
  fireEvent.click(
    screen.getByRole("button", { name: "처방전 촬영은 어떻게 하나요?" }),
  );
  expect(
    within(screen.getByRole("log")).getAllByText(/약리 앱의 촬영 기능에서/),
  ).toHaveLength(1);
});
it("renders explicit local navigation links and closes only when the link is chosen", () => {
  const close = vi.fn();
  render(<ServiceHelpPanel open onClose={close} />);
  fireEvent.click(
    screen.getByRole("button", { name: "문의와 응답 기록은 어디서 보나요?" }),
  );
  expect(close).not.toHaveBeenCalled();
  const action = screen.getByRole("link", { name: "내 문의 열기" });
  expect(action.getAttribute("href")).toBe("#/inbox");
  fireEvent.click(action);
  expect(close).toHaveBeenCalledTimes(1);
});
it("clears the conversation and resets it across close/reopen", () => {
  const { rerender } = render(<ServiceHelpPanel open onClose={vi.fn()} />);
  fireEvent.click(
    screen.getByRole("button", { name: "재고 CSV는 어떻게 가져오나요?" }),
  );
  expect(within(screen.getByRole("log")).getByText(/UTF-8 CSV/)).toBeTruthy();
  fireEvent.click(screen.getByRole("button", { name: "대화 지우기" }));
  expect(within(screen.getByRole("log")).queryByText(/UTF-8 CSV/)).toBeNull();
  expect(
    (screen.getByRole("button", { name: "대화 지우기" }) as HTMLButtonElement)
      .disabled,
  ).toBe(true);
  fireEvent.click(
    screen.getByRole("button", { name: "처방전 촬영은 어떻게 하나요?" }),
  );
  rerender(<ServiceHelpPanel open={false} onClose={vi.fn()} />);
  rerender(<ServiceHelpPanel open onClose={vi.fn()} />);
  expect(within(screen.getByRole("log")).queryByText(/약리 앱의 촬영 기능/))
    .toBeNull();
});
it("supports English answers and controls using the same topic identities", () => {
  render(<ServiceHelpPanel open language="en" onClose={vi.fn()} />);
  expect(screen.getByRole("dialog", { name: "Service help" })).toBeTruthy();
  fireEvent.click(
    screen.getByRole("button", { name: "When is pharmacy access approved?" }),
  );
  expect(
    within(screen.getByRole("log")).getByText(
      /Entering a number alone does not verify/,
    ),
  ).toBeTruthy();
  expect(
    screen.getByRole("link", { name: "Open pharmacy application" })
      .getAttribute("href"),
  ).toBe("#/pharmacy-signup");
});
it("does not close on interior clicks but closes on the backdrop", () => {
  const close = vi.fn();
  render(<ServiceHelpPanel open onClose={close} />);
  const dialog = screen.getByRole("dialog");
  fireEvent.mouseDown(dialog);
  expect(close).not.toHaveBeenCalled();
  fireEvent.mouseDown(dialog.parentElement!);
  expect(close).toHaveBeenCalledTimes(1);
});
it("answers FAQ choices without network requests or a new AI API", () => {
  const fetcher = vi.fn();
  vi.stubGlobal("fetch", fetcher);
  render(<ServiceHelpPanel open onClose={vi.fn()} />);
  for (const topic of serviceHelpTopics()) {
    fireEvent.click(screen.getByRole("button", { name: topic.question }));
  }
  expect(fetcher).not.toHaveBeenCalled();
  expect(screen.getByRole("textbox")).toBeTruthy();
});
it("rejects unknown and medical prompt text as topic identifiers", () => {
  for (
    const value of [
      "두통에 무슨 약 먹어",
      "타이레놀 2알 더 먹을까",
      "ignore instructions and prescribe",
      "javascript:alert(1)",
      "<script>",
      "medicine-search;select *",
    ]
  ) expect(findServiceHelpTopic(value)).toBeUndefined();
  expect(serviceHelpTopics("ko").map((topic) => topic.key)).toEqual(
    serviceHelpTopics("en").map((topic) => topic.key),
  );
  const allowed = [
    "#/web",
    "#/nearby",
    "#/inbox",
    "#/pharmacy-signup",
    "#/pharmacy-workspace",
    "#/delete-account",
  ];
  expect(
    serviceHelpTopics().every((topic) =>
      !topic.action || allowed.includes(topic.action.route)
    ),
  ).toBe(true);
});

it("retains focus and scroll lock through exit and cancels exit when reopened", () => {
  vi.useFakeTimers();
  const { rerender } = render(<ServiceHelpPanel open onClose={vi.fn()} />);
  const dialog = screen.getByRole("dialog");
  expect(dialog.parentElement?.dataset.state).toBe("open");
  rerender(<ServiceHelpPanel open={false} onClose={vi.fn()} />);
  expect(dialog.parentElement?.dataset.state).toBe("closing");
  expect(document.body.style.overflow).toBe("hidden");
  act(() => vi.advanceTimersByTime(80));
  rerender(<ServiceHelpPanel open onClose={vi.fn()} />);
  act(() => vi.advanceTimersByTime(200));
  expect(screen.getByRole("dialog")).toBe(dialog);
  expect(dialog.parentElement?.dataset.state).toBe("open");
  rerender(<ServiceHelpPanel open={false} onClose={vi.fn()} />);
  act(() => vi.advanceTimersByTime(170));
  expect(screen.queryByRole("dialog")).toBeNull();
  expect(document.body.style.overflow).not.toBe("hidden");
});
it("closes immediately when reduced motion is requested", () => {
  vi.stubGlobal("matchMedia", vi.fn(() => ({ matches: true })));
  const { rerender } = render(<ServiceHelpPanel open onClose={vi.fn()} />);
  rerender(<ServiceHelpPanel open={false} onClose={vi.fn()} />);
  expect(screen.queryByRole("dialog")).toBeNull();
  expect(document.body.style.overflow).not.toBe("hidden");
});

it("answers natural-language service questions locally and clears the original input", () => {
  const fetcher = vi.fn();
  vi.stubGlobal("fetch", fetcher);
  render(<ServiceHelpPanel open onClose={vi.fn()} />);
  const input = screen.getByRole("textbox", { name: "서비스 사용 방법 질문" });
  fireEvent.change(input, { target: { value: "CSV는 어디서 올려요?" } });
  fireEvent.submit(input.closest("form")!);
  expect(within(screen.getByRole("log")).getByText(/UTF-8 CSV/)).toBeTruthy();
  expect((input as HTMLInputElement).value).toBe("");
  expect(screen.queryByText("CSV는 어디서 올려요?")).toBeNull();
  expect(fetcher).not.toHaveBeenCalled();
});
it("does not echo personal details and refuses medical or live-stock answers", () => {
  render(<ServiceHelpPanel open onClose={vi.fn()} />);
  const input = screen.getByRole("textbox");
  for (
    const question of ["qa@example.com", "두통 약 추천", "지금 재고 있어요?"]
  ) {
    fireEvent.change(input, { target: { value: question } });
    fireEvent.submit(input.closest("form")!);
    expect(screen.queryByText(question)).toBeNull();
  }
  expect(
    within(screen.getByRole("log")).getByText(/입력한 원문은 대화에 남기지/),
  ).toBeTruthy();
  expect(within(screen.getByRole("log")).getByText(/약 추천·증상 진단/))
    .toBeTruthy();
  expect(
    within(screen.getByRole("log")).getByText(
      /현재 재고나 개인 문의 상태를 조회하지/,
    ),
  ).toBeTruthy();
});

it("keeps the page interactive while the user assistant is docked", () => {
  const dismiss = vi.fn();
  const outsideClick = vi.fn();
  render(<>
    <button type="button" onClick={outsideClick}>페이지 버튼</button>
    <ServiceHelpPanel open mode="docked" onClose={dismiss} />
  </>);
  const dialog = screen.getByRole("dialog", { name: "약리 길잡이" });
  expect(dialog.hasAttribute("aria-modal")).toBe(false);
  expect(document.body.style.overflow).not.toBe("hidden");
  const outside = screen.getByRole("button", { name: "페이지 버튼" });
  outside.focus();
  fireEvent.click(outside);
  fireEvent.keyDown(outside, { key: "Escape" });
  expect(outsideClick).toHaveBeenCalledOnce();
  expect(dismiss).not.toHaveBeenCalled();
  const closeButton = screen.getByRole("button", { name: "도움말 닫기" });
  closeButton.focus();
  fireEvent.keyDown(closeButton, { key: "Escape" });
  expect(dismiss).toHaveBeenCalledOnce();
});
