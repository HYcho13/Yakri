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
import { MedicinePhotos } from "./MedicinePhotos";
import {
  loadMedicinePhotos,
  PHOTO_LOAD_TIMEOUT_MS,
} from "./medicinePhotoRepository";
vi.mock("./medicinePhotoRepository", () => ({
  loadMedicinePhotos: vi.fn(),
  PHOTO_LOAD_TIMEOUT_MS: 10000,
}));
afterEach(() => {
  cleanup();
  vi.useRealTimers();
  vi.clearAllMocks();
});
it("Offers retry after catalog failure and renders the recovered image", async () => {
  vi.mocked(loadMedicinePhotos)
    .mockRejectedValueOnce(new Error("offline"))
    .mockResolvedValue({ pill: "https://example.invalid/pill.jpg", box: null });
  render(<MedicinePhotos code="one" name="QA 약" />);
  fireEvent.click(await screen.findByText("사진 목록 다시 불러오기"));
  expect(await screen.findByAltText("QA 약 낱알 사진")).toBeTruthy();
  expect(screen.getByText("확인된 박스 사진을 준비 중이에요.")).toBeTruthy();
});
it("Bounds stalled images and retries without leaving an empty frame", async () => {
  vi.useFakeTimers();
  vi.mocked(loadMedicinePhotos).mockResolvedValue({
    pill: "https://example.invalid/pill.jpg",
    box: null,
  });
  render(<MedicinePhotos code="one" name="QA 약" />);
  await act(async () => {});
  await act(async () => {
    await vi.advanceTimersByTimeAsync(PHOTO_LOAD_TIMEOUT_MS);
  });
  expect(screen.getByText("사진을 불러오지 못했어요.")).toBeTruthy();
  fireEvent.click(screen.getByText("낱알 사진 다시 불러오기"));
  expect(screen.getByAltText("QA 약 낱알 사진")).toBeTruthy();
  fireEvent.load(screen.getByAltText("QA 약 낱알 사진"));
  await act(async () => {
    await vi.advanceTimersByTimeAsync(PHOTO_LOAD_TIMEOUT_MS);
  });
  expect(screen.queryByText("사진을 불러오지 못했어요.")).toBeNull();
});
it("Ignores an earlier product response after the selected product changes", async () => {
  let resolve!: (pair: any) => void;
  vi.mocked(loadMedicinePhotos)
    .mockImplementationOnce(() => new Promise((r) => (resolve = r)))
    .mockResolvedValue({ pill: null, box: null });
  const { rerender } = render(<MedicinePhotos code="old" name="이전 약" />);
  rerender(<MedicinePhotos code="new" name="새 약" />);
  await screen.findByText("제공된 낱알 사진이 없어요.");
  await act(async () =>
    resolve({ pill: "https://example.invalid/old.jpg", box: null }),
  );
  expect(screen.queryByAltText("새 약 낱알 사진")).toBeNull();
});
