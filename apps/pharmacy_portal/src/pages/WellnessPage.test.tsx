// @vitest-environment jsdom
import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, expect, it } from "vitest";
import { WellnessPage } from "./WellnessPage";

afterEach(cleanup);

it("shows exam-season food guidance and independent skin-care navigation", () => {
  render(<WellnessPage track="exam"/>);
  expect(screen.getByRole("heading", { name:"수험생" })).toBeTruthy();
  expect(screen.getByRole("heading", { name:"에너지젤" })).toBeTruthy();
  expect(screen.getByRole("link", { name:"피부케어" }).getAttribute("href")).toBe("#/skin-care");
});

it("routes prescriptions to existing medicine lookup", () => {
  render(<WellnessPage track="skin"/>);
  expect(screen.getByRole("heading", { name:"더모코스메틱" })).toBeTruthy();
  expect(screen.getByRole("link", { name:"처방받은 약 찾아보기" }).getAttribute("href")).toBe("#/web?view=patient");
});


it("keeps cart items across categories and a failed payment, then completes one sample order", () => {
  const { rerender } = render(<WellnessPage track="exam" />);
  fireEvent.click(screen.getByRole("button", { name: "포도 에너지젤 담기" }));
  rerender(<WellnessPage track="skin" />);
  fireEvent.click(screen.getByRole("button", { name: "보습 크림 담기" }));
  fireEvent.click(screen.getByRole("button", { name: "주문 확인" }));
  expect(screen.getByText("포도 에너지젤 × 1")).toBeTruthy();
  expect(screen.getByText("보습 크림 × 1")).toBeTruthy();
  fireEvent.click(screen.getByRole("button", { name: "실패 시연" }));
  expect(screen.getByRole("alert").textContent).toContain("담은 상품을 유지");
  fireEvent.click(screen.getByRole("button", { name: "테스트 결제 다시 시도" }));
  expect(screen.getByRole("heading", { name: "테스트 주문 완료" })).toBeTruthy();
  expect(screen.getByRole("status").textContent).toContain("승인");
  expect(screen.queryByRole("button", { name: "테스트 결제 승인" })).toBeNull();
});
