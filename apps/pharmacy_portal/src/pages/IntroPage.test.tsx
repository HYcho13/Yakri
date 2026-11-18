// @vitest-environment jsdom

import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { IntroPage } from "./IntroPage";

afterEach(() => {
  cleanup();
  vi.restoreAllMocks();
});

it("제목을 한 번만 읽고 스크롤에 따라 히어로 위치를 갱신한다", () => {
  const frames: FrameRequestCallback[] = [];
  vi.spyOn(window, "requestAnimationFrame").mockImplementation((callback) => {
    frames.push(callback);
    return frames.length;
  });
  vi.spyOn(window, "cancelAnimationFrame").mockImplementation(() => undefined);

  render(<IntroPage />);
  expect(
    screen.getByRole("heading", {
      level: 1,
      name: "약을 찾는 길, 이제 확인부터.",
    }),
  ).toBeTruthy();

  const hero = screen.getByRole("heading", { level: 1 }).closest("section")!;
  Object.defineProperty(hero, "offsetHeight", {
    configurable: true,
    value: 1000,
  });
  vi.spyOn(hero, "getBoundingClientRect").mockReturnValue(
    { top: -400 } as DOMRect,
  );
  frames.shift()?.(0);
  fireEvent.scroll(window);
  frames.shift()?.(0);

  expect(hero.style.getPropertyValue("--intro-title-shift")).toBe("-32px");
  expect(hero.style.getPropertyValue("--intro-mark-angle")).toBe("8deg");
});

it("시연 응답과 실제 담당자 응답을 구분해 안내한다", () => {
  render(<IntroPage />);
  expect(screen.getByText(/시연 환경에서는 모의 응답이 제공될 수 있습니다/))
    .toBeTruthy();
  expect(screen.getByText(/담당자의 수동 응답과 시연용 자동 응답을 구분/))
    .toBeTruthy();
  expect(screen.queryByText(/실제 참여 약국에 같은 내용을 전달/)).toBeNull();
});
