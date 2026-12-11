// @vitest-environment jsdom
import { cleanup, fireEvent, render, screen, within } from "@testing-library/react";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { DemoShowcasePage } from "./DemoShowcasePage";

beforeEach(() => vi.stubEnv('VITE_YAKRI_FULL_SHOWCASE', 'false'));
afterEach(() => {
  cleanup();
  vi.unstubAllEnvs();
});

it("switches between a single patient and terminal view without reloading either app", () => {
  vi.stubEnv("VITE_YAKRI_FLUTTER_PREVIEWS", "true");
  render(<DemoShowcasePage />);
  const switcher = screen.getByRole("group", { name: "앱 화면 선택" });
  const patientButton = within(switcher).getByRole("button", { name: "환자 앱" });
  const terminalButton = within(switcher).getByRole("button", { name: "약국 단말기 앱" });
  const patient = screen.getByTitle("환자 앱");
  expect(patient.getAttribute("src")).toBe("/app/?lang=ko");

  expect(patientButton.getAttribute("aria-pressed")).toBe("true");
  expect(screen.queryByTitle("약국 단말기 앱")).toBeNull();

  fireEvent.click(terminalButton);
  const terminal = screen.getByTitle("약국 단말기 앱");
  expect(terminalButton.getAttribute("aria-pressed")).toBe("true");
  expect(patient.closest("article")?.hidden).toBe(true);
  expect(terminal.closest("article")?.hidden).toBe(false);
  expect(screen.getByRole("link", { name: "새 탭에서 열기" }).getAttribute("href")).toBe("/terminal/");

  fireEvent.click(patientButton);
  expect(screen.getByTitle("환자 앱")).toBe(patient);
  expect(screen.getByTitle("약국 단말기 앱")).toBe(terminal);
  expect(patient.closest("article")?.hidden).toBe(false);
  expect(terminal.closest("article")?.hidden).toBe(true);
});

describe("DemoShowcasePage", () => {
  it("기본 동시 시연 화면에서 환자 핸드폰, 약사 단말기, 시연 고지, 시험 판정 OFF를 보여준다", () => {
    render(<DemoShowcasePage />);

    expect(
      screen.getByText(/발표·평가용 인터랙티브 시연 · 합성 데이터/),
    ).toBeTruthy();
    expect(screen.getByLabelText("환자용 핸드폰 시연 화면")).toBeTruthy();
    expect(screen.getByLabelText("약사 응답 단말기 시연 화면")).toBeTruthy();
    expect(screen.getByText("시험 판정 OFF")).toBeTruthy();
    expect(
      screen.getByRole("link", { name: /의약품안전나라/ }).getAttribute("href"),
    ).toBe("https://nedrug.mfds.go.kr/searchDrug");
  });

  it("환자 익명 문의 → 약사 단말기 전 품목 수동 응답 → 환자 직접 응답 및 10분 만료 전환이 연동된다", () => {
    render(<DemoShowcasePage />);

    const phone = screen.getByLabelText("환자용 핸드폰 시연 화면");
    const terminal = screen.getByLabelText("약사 응답 단말기 시연 화면");

    // 1. 환자가 두 번째 의약품 추가 선택 후 익명 문의 전송
    fireEvent.click(
      within(phone).getByRole("button", {
        name: /아스피린프로텍트정100밀리그램/,
      }),
    );
    fireEvent.click(
      within(phone).getByRole("button", {
        name: /선택한 2품목으로 약국에 문의 보내기/,
      }),
    );

    expect(
      within(phone).getByText(/익명 문의를 보냈어요/),
    ).toBeTruthy();

    // 2. 약사 단말기에서는 전 품목 수동 선택 전까지 전송 버튼이 비활성화됨
    const sendButton = within(terminal).getByRole("button", {
      name: "환자에게 수동 응답 전송",
    }) as HTMLButtonElement;
    expect(sendButton.disabled).toBe(true);

    // 1번 품목 선택
    const firstItemGroup = within(terminal).getByRole("group", {
      name: "타이레놀8시간이알서방정(아세트아미노펜) 수동 응답",
    });
    fireEvent.click(
      within(firstItemGroup).getByRole("button", {
        name: /원처방약 보유 응답/,
      }),
    );
    expect(sendButton.disabled).toBe(true);

    // 2번 품목 선택 후 전송 가능
    const secondItemGroup = within(terminal).getByRole("group", {
      name: "아스피린프로텍트정100밀리그램 수동 응답",
    });
    fireEvent.click(
      within(secondItemGroup).getByRole("button", {
        name: /동일성분 후보 약사 상담 가능/,
      }),
    );
    expect(sendButton.disabled).toBe(false);

    fireEvent.click(sendButton);

    // 3. 환자 핸드폰에 약국 직접 응답과 10분 만료 미리보기 반영
    expect(within(phone).getAllByText("약국 직접 응답").length).toBeGreaterThan(
      0,
    );
    expect(
      within(phone).getByText("동일성분 후보 약사 상담 가능"),
    ).toBeTruthy();

    fireEvent.click(
      within(phone).getByRole("button", { name: "10분 만료 상태 미리보기" }),
    );
    expect(within(phone).getByText("응답 만료 · 재확인 필요")).toBeTruthy();
  });

  it("약국 설정(약사) 탭에서 붙여넣기 저장, CSV 2단계 검증·확정, 시험 판정 ON 연동이 동작한다", () => {
    render(<DemoShowcasePage />);

    fireEvent.click(
      screen.getByRole("button", { name: "약국 설정 (약사)" }),
    );
    const settings = screen.getByLabelText("약사 입장의 약국 설정 시연 화면");

    // 1. 약국 정보 붙여넣기 → 자동 채우기 → 공유 초안 저장 (v1 -> v2)
    fireEvent.change(
      within(settings).getByLabelText(/약국 정보 붙여넣기/),
      {
        target: {
          value: "주소: 서울특별시 종로구 새문안로 99\n영업시간: 평일 09:00–20:30",
        },
      },
    );
    fireEvent.click(
      within(settings).getByRole("button", { name: "초안 자동 채우기" }),
    );
    fireEvent.click(
      within(settings).getByRole("button", {
        name: /공유 초안 저장/,
      }),
    );
    expect(within(settings).getByText("초안 v2")).toBeTruthy();

    // 2. 잘못된 CSV 헤더는 1단계 검증에서 차단
    const csvArea = within(settings).getByLabelText(/CSV 내용/);
    fireEvent.change(csvArea, {
      target: { value: "환자이름,약품코드,수량\n홍길동,646901120,5" },
    });
    fireEvent.click(
      within(settings).getByRole("button", {
        name: "1단계: CSV 검증 · 미리보기",
      }),
    );
    expect(within(settings).getByRole("alert").textContent).toContain(
      "5개 정규 열",
    );

    // 3. 샘플 CSV 불러오기 → 1단계 통과 → 명시적 체크 전까지 2단계 비활성화 → 체크 후 확정 반영
    fireEvent.click(
      within(settings).getByRole("button", { name: "샘플 CSV 불러오기" }),
    );
    fireEvent.click(
      within(settings).getByRole("button", {
        name: "1단계: CSV 검증 · 미리보기",
      }),
    );
    const commitBtn = within(settings).getByRole("button", {
      name: "2단계: 명시적 확정 반영",
    }) as HTMLButtonElement;
    expect(commitBtn.disabled).toBe(true);

    fireEvent.click(
      within(settings).getByLabelText(/기준시각과 공식 품목명을 확인했으며/),
    );
    expect(commitBtn.disabled).toBe(false);
    fireEvent.click(commitBtn);
    expect(within(settings).getByText("현재 4품목")).toBeTruthy();

    // 4. 시험 판정 모드 켜기 후 약사 단말기에서 참고 판정 표시 확인 (환자 자동 회신 없음)
    fireEvent.click(
      within(settings).getByLabelText(/단말기 시험 판정 꺼짐/),
    );
    fireEvent.click(
      screen.getByRole("button", { name: "약사 응답 단말기" }),
    );
    const terminal = screen.getByLabelText("약사 응답 단말기 시연 화면");
    expect(within(terminal).getByText("시험 판정 ON (참고용)")).toBeTruthy();
    expect(within(terminal).getByRole("note").textContent).toContain(
      "[시험 판정]",
    );
  });
});

it("keeps opened demo apps when entering and exiting page-level presentation", () => {
  vi.stubEnv("VITE_YAKRI_FLUTTER_PREVIEWS", "true");
  render(<DemoShowcasePage />);
  const stage = screen.getByRole("main");
  const patient = screen.getByTitle("환자 앱");

  fireEvent.click(screen.getByRole("button", { name: "발표용 전체화면" }));
  expect(stage.getAttribute("data-presentation")).toBe("true");

  fireEvent.click(screen.getByRole("button", { name: "약국 단말기 앱" }));
  const terminal = screen.getByTitle("약국 단말기 앱");
  fireEvent.keyDown(document, { key: "Escape" });

  expect(stage.hasAttribute("data-presentation")).toBe(false);
  expect(terminal.closest("article")?.hidden).toBe(false);
  expect(screen.getByTitle("환자 앱")).toBe(patient);
  expect(screen.getByTitle("약국 단말기 앱")).toBe(terminal);
});

it("uses the Flutter preview for synthetic mode and keeps its session when switching modes", () => {
  vi.stubEnv("VITE_YAKRI_FLUTTER_PREVIEWS", "true");
  render(<DemoShowcasePage />);
  expect(screen.queryByTitle("약리 합성 시연 앱")).toBeNull();
  fireEvent.click(screen.getByRole("button", { name: "합성 데이터 시연" }));
  const preview = screen.getByTitle("약리 합성 시연 앱");
  expect(preview.getAttribute("src")).toBe("/synthetic/index.html");
  expect(screen.queryByRole("button", { name: "핸드폰 (사용자)" })).toBeNull();
  fireEvent.click(screen.getByRole("button", { name: "서버 연동 앱" }));
  expect(preview.closest("section")?.hidden).toBe(true);
  fireEvent.click(screen.getByRole("button", { name: "합성 데이터 시연" }));
  expect(screen.getByTitle("약리 합성 시연 앱")).toBe(preview);
  expect(preview.closest("section")?.hidden).toBe(false);
});
