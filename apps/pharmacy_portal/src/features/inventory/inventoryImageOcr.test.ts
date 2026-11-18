// @vitest-environment jsdom
import { afterEach, expect, it, vi } from "vitest";
const ocr = vi.hoisted(() => ({
  create: vi.fn(),
  recognize: vi.fn(),
  parameters: vi.fn(),
  terminate: vi.fn(async () => {}),
}));
vi.mock(
  "tesseract.js",
  () => ({ createWorker: ocr.create, PSM: { AUTO: "3" } }),
);
import { recognizeInventoryImage } from "./inventoryImageOcr";
afterEach(() => {
  vi.unstubAllGlobals();
  vi.clearAllMocks();
});
it("loads only same-origin engine/language assets and releases decoded image and worker", async () => {
  const close = vi.fn();
  vi.stubGlobal(
    "createImageBitmap",
    vi.fn(async () => ({ width: 1000, height: 1000, close })),
  );
  ocr.create.mockResolvedValue({
    recognize: ocr.recognize,
    setParameters: ocr.parameters,
    terminate: ocr.terminate,
  });
  ocr.recognize.mockResolvedValue({ data: { text: "001 시험약 10 정" } });
  const file = new File(["png"], "stock.png", { type: "image/png" });
  const result = await recognizeInventoryImage(file, {
    signal: new AbortController().signal,
    onProgress: vi.fn(),
  });
  expect(result).toBe("001 시험약 10 정");
  expect(close).toHaveBeenCalledTimes(1);
  const settings = ocr.create.mock.calls[0][2];
  for (const key of ["workerPath", "corePath", "langPath"]) {
    expect(new URL(settings[key]).origin).toBe(window.location.origin);
  }
  expect(settings.cacheMethod).toBe("none");
  expect(ocr.recognize).toHaveBeenCalledWith(file);
  expect(ocr.terminate).toHaveBeenCalledTimes(1);
});
it("rejects oversized or non-image files before launching an OCR worker", async () => {
  await expect(
    recognizeInventoryImage(
      new File(["pdf"], "stock.pdf", { type: "application/pdf" }),
      { signal: new AbortController().signal, onProgress: vi.fn() },
    ),
  ).rejects.toThrow(/JPG/);
  expect(ocr.create).not.toHaveBeenCalled();
});
it("terminates the worker when recognition fails and refuses excessive decoded pixels", async () => {
  vi.stubGlobal(
    "createImageBitmap",
    vi.fn(async () => ({ width: 1000, height: 1000, close: vi.fn() })),
  );
  ocr.create.mockResolvedValue({
    recognize: ocr.recognize,
    setParameters: ocr.parameters,
    terminate: ocr.terminate,
  });
  ocr.recognize.mockRejectedValue(Error("worker failed"));
  await expect(
    recognizeInventoryImage(
      new File(["png"], "stock.png", { type: "image/png" }),
      { signal: new AbortController().signal, onProgress: vi.fn() },
    ),
  ).rejects.toThrow("worker failed");
  expect(ocr.terminate).toHaveBeenCalledTimes(1);
  vi.stubGlobal(
    "createImageBitmap",
    vi.fn(async () => ({ width: 10000, height: 10000, close: vi.fn() })),
  );
  await expect(
    recognizeInventoryImage(
      new File(["png"], "stock.png", { type: "image/png" }),
      { signal: new AbortController().signal, onProgress: vi.fn() },
    ),
  ).rejects.toThrow(/화소/);
});
