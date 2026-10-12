// @vitest-environment jsdom
import { afterEach, expect, it } from "vitest";
import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { useState } from "react";
import { LocalizedContent } from "./LocalizedContent";
import { useWebsiteLanguage } from "./websiteLanguage";
import { translateUI } from "./translateUI";
afterEach(() => {
  cleanup();
  localStorage.clear();
});
function Example() {
  const { choose } = useWebsiteLanguage();
  const [value, setValue] = useState("");
  return (
    <LocalizedContent>
      <section>
        <button onClick={() => choose("en")}>English</button>
        <button onClick={() => choose("ko")}>한국어</button>
        <h1>내 계정</h1>
        <label htmlFor="email">이메일</label>
        <input
          id="email"
          value={value}
          onChange={(e) => setValue(e.target.value)}
          placeholder="담당자 이메일"
        />
        <p role="status">{`${12}초 후 다시 받기`}</p>
        <span translate="no">계정 삭제</span>
        <a href="#/pharmacy">약국포털</a>
      </section>
    </LocalizedContent>
  );
}
it("changes visible text, labels and dynamic messages while preserving native form identity and values", () => {
  render(<Example />);
  const input = screen.getByLabelText("이메일") as HTMLInputElement;
  fireEvent.change(input, { target: { value: "약국@example.com" } });
  fireEvent.click(screen.getByText("English"));
  expect(screen.getByRole("heading", { name: "My account" })).toBeTruthy();
  expect(screen.getByLabelText("Email")).toBe(input);
  expect(input.value).toBe("약국@example.com");
  expect(input.placeholder).toBe("Staff email");
  expect(screen.getByRole("status").textContent).toBe("Resend in 12 seconds");
  expect(screen.getByText("계정 삭제")).toBeTruthy();
  expect(
    screen.getByRole("link", { name: "Pharmacy portal" }).getAttribute("href"),
  ).toBe("#/pharmacy");
  fireEvent.click(screen.getByText("한국어"));
  expect(screen.getByLabelText("이메일")).toBe(input);
  expect(document.documentElement.lang).toBe("ko");
});
it("preserves unknown official names and translates counters and failure guidance", () => {
  expect(translateUI("타이레놀8시간이알서방정", "en")).toBe(
    "타이레놀8시간이알서방정",
  );
  expect(translateUI("3/5개 품목 확인", "en")).toBe("3/5 items checked");
  expect(translateUI("인증 링크를 다시 받아 주세요", "en")).toBe(
    "Request a new verification link",
  );
  expect(translateUI("문의 수신함을 불러오지 못했어요.", "en")).toBe(
    "Could not load the inbox.",
  );
});
