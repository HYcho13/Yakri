// @vitest-environment jsdom
import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, expect, it, vi } from "vitest";
import { PharmacySetupEditor } from "./PharmacySetupEditor";
import {
  type PharmacySetup,
  SetupDraftConflict,
} from "./pharmacySetupRepository";

afterEach(cleanup);

const record: PharmacySetup = {
  pharmacy_name: "시험 약국",
  address: "공식 주소",
  phone: "",
  hours: "",
  inventory_source: "pending",
  version: 2,
  updated_at: null,
  inventory_count: 3,
};

it("fills a scoped draft, then shares only supported fields after explicit save", async () => {
  const save = vi.fn(async () => ({ ...record, version: 3 }));
  const repository = {
    findPharmacies: vi.fn(),
    read: vi.fn(async () => record),
    save,
  };
  render(<PharmacySetupEditor pharmacyId="selected" repository={repository} />);
  const source = await screen.findByLabelText("약국 정보 붙여넣기");
  fireEvent.change(source, {
    target: {
      value:
        "약국명: 시험 약국\n영업시간: 월~금 09:00–18:00\n재고 파일: CSV\n사용하지 않는 항목: 삭제",
    },
  });
  fireEvent.click(screen.getByRole("button", { name: "초안 자동 채우기" }));
  expect(screen.getByDisplayValue("월~금 09:00–18:00")).toBeTruthy();
  expect(save).not.toHaveBeenCalled();
  expect(source).toHaveProperty("value", "");
  fireEvent.click(screen.getByRole("button", { name: "공유 초안 저장" }));
  await screen.findByText("약국 초기 설정 초안을 공유했어요.");
  expect(save).toHaveBeenCalledWith("selected", 2, {
    address: "공식 주소",
    phone: "",
    hours: "월~금 09:00–18:00",
    inventory_source: "csv",
  });
});

it("rejects a different pharmacy and refreshes after a version conflict", async () => {
  const save = vi.fn(async () => {
    throw new SetupDraftConflict();
  });
  const read = vi.fn(async () => record);
  render(
    <PharmacySetupEditor
      pharmacyId="selected"
      repository={{ findPharmacies: vi.fn(), read, save }}
    />,
  );
  const source = await screen.findByLabelText("약국 정보 붙여넣기");
  fireEvent.change(source, {
    target: { value: "약국명: 다른 약국\n주소: 다른 주소" },
  });
  fireEvent.click(screen.getByRole("button", { name: "초안 자동 채우기" }));
  expect(screen.getByRole("alert").textContent).toContain(
    "선택한 약국과 달라요",
  );
  expect(screen.getByDisplayValue("공식 주소")).toBeTruthy();
  fireEvent.click(screen.getByRole("button", { name: "공유 초안 저장" }));
  await screen.findByText(/다른 담당자가 먼저 저장했어요/);
  expect(screen.getByRole("button", { name: "공유 초안 저장" })).toHaveProperty(
    "disabled",
    true,
  );
  fireEvent.click(screen.getByRole("button", { name: "다시 불러오기" }));
  await screen.findByLabelText("약국 정보 붙여넣기");
  expect(read).toHaveBeenCalledTimes(2);
});

it("requires explicit approval to publish saved hours and stock", async () => {
  const hours = "월~금 09:00–18:00";
  const saveGuidePublication = vi.fn(async () => ({ hours, stock_enabled: true, version: 1 }));
  render(
    <PharmacySetupEditor
      pharmacyId="selected"
      showGuidePublication
      repository={{
        findPharmacies: vi.fn(),
        read: async () => ({ ...record, hours }),
        save: vi.fn(),
        readGuidePublication: async () => ({ hours: null, stock_enabled: false, version: 0 }),
        saveGuidePublication,
      }}
    />,
  );

  fireEvent.click(await screen.findByRole("checkbox", { name: /저장된 영업시간 공개/ }));
  fireEvent.click(screen.getByRole("checkbox", { name: /CSV 재고 기록/ }));
  expect(saveGuidePublication).not.toHaveBeenCalled();
  fireEvent.click(screen.getByRole("button", { name: "공개 설정 저장" }));
  await screen.findByText("길잡이 공개 설정을 저장했어요.");
  expect(saveGuidePublication).toHaveBeenCalledWith("selected", 0, record.version, true);
});
