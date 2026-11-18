export type InventoryImageOcr = (file: File, options: {
  signal: AbortSignal;
  onProgress: (progress: number) => void;
}) => Promise<string>;

export const recognizeInventoryImage: InventoryImageOcr = async (
  file,
  options,
) => {
  if (
    !/\.(?:png|jpe?g)$/i.test(file.name) ||
    !["image/png", "image/jpeg"].includes(file.type) ||
    file.size > 10 * 1024 * 1024 || file.size === 0
  ) {
    throw Error("10MB 이하의 JPG·PNG 재고표 이미지를 선택해 주세요.");
  }
  if (options.signal.aborted) {
    throw new DOMException("취소했어요.", "AbortError");
  }
  if (typeof createImageBitmap !== "function") {
    throw Error(
      "이 브라우저는 사진 인식을 지원하지 않아요. 최신 브라우저 또는 재고 행 직접 입력을 이용해 주세요.",
    );
  }
  const image = await createImageBitmap(file);
  try {
    if (
      image.width * image.height > 20000000 || image.width < 100 ||
      image.height < 100
    ) {
      throw Error("이미지는 100px 이상·2천만 화소 이하로 선택해 주세요.");
    }
  } finally {
    image.close();
  }
  const { createWorker, PSM } = await import("tesseract.js");
  if (options.signal.aborted) {
    throw new DOMException("취소했어요.", "AbortError");
  }
  const root =
    new URL(`${import.meta.env.BASE_URL}ocr/`, window.location.origin).href;
  let stopped = false;
  let worker: Awaited<ReturnType<typeof createWorker>> | undefined;
  let rejectStop: (reason: Error) => void = () => {};
  const stop = new Promise<never>((_, reject) => {
    rejectStop = reject;
  });
  const abort = () => {
    stopped = true;
    rejectStop(new DOMException("인식을 취소했어요.", "AbortError"));
    void worker?.terminate();
  };
  options.signal.addEventListener("abort", abort, { once: true });
  const timeout = window.setTimeout(() => {
    stopped = true;
    rejectStop(Error("인식 시간이 길어졌어요. 표를 잘라 다시 시도해 주세요."));
    void worker?.terminate();
  }, 90000);
  try {
    const ready = createWorker(["kor", "eng"], 1, {
      workerPath: `${root}worker.min.js`,
      langPath: root.replace(/\/$/, ""),
      corePath: root,
      workerBlobURL: false,
      cacheMethod: "none",
      logger: (message) => {
        if (!stopped && message.status === "recognizing text") {
          options.onProgress(message.progress);
        }
      },
      errorHandler: () =>
        rejectStop(
          Error("이미지를 인식하지 못했어요. 연결과 파일을 확인해 주세요."),
        ),
    });
    void ready.then((created) => {
      worker = created;
      if (stopped) void created.terminate();
    }, () => {});
    worker = await Promise.race([ready, stop]);
    await worker.setParameters({
      tessedit_pageseg_mode: PSM.AUTO,
      preserve_interword_spaces: "1",
    });
    const result = await Promise.race([worker.recognize(file), stop]);
    return result.data.text;
  } finally {
    stopped = true;
    window.clearTimeout(timeout);
    options.signal.removeEventListener("abort", abort);
    await worker?.terminate();
  }
};
