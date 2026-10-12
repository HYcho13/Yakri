import photoAsset from "../../../../patient_app/assets/data/medicine_photos.json?url";
import packageCatalog from "../../../../patient_app/assets/data/medicine_package_photos.json";

export type PhotoEntry = {
  itemSeq: string;
  name: string;
  insuranceCodes: string[];
  imageUrl: string;
};
export type PackageEntry = {
  itemSeq: string;
  imageUrl: string;
  sourceUrl: string;
  rightsEvidence: string;
  reviewedAt: string;
  packageLabel: string;
  width: number;
  height: number;
  crop?: number[];
};
export type PhotoPair = { pill: string | null; box: PackageEntry | null };

function https(value: string) {
  try {
    const url = new URL(value);
    return url.protocol === "https:" && !url.username && !url.password;
  } catch {
    return false;
  }
}

export function matchMedicinePhotos(
  code: string,
  items: PhotoEntry[],
  packages: PackageEntry[],
): PhotoPair {
  const matches = items.filter(
    (item) => item.itemSeq === code || item.insuranceCodes.includes(code),
  );
  if (matches.length !== 1) return { pill: null, box: null };
  const item = matches[0];
  const box =
    packages.find((entry) => {
      const crop = entry.crop ?? [0, 0, 1, 1];
      return (
        entry.itemSeq === item.itemSeq &&
        https(entry.imageUrl) &&
        https(entry.sourceUrl) &&
        entry.rightsEvidence?.trim() &&
        entry.packageLabel?.trim() &&
        /^\d{4}-\d{2}-\d{2}$/.test(entry.reviewedAt) &&
        Number.isInteger(entry.width) &&
        Number.isInteger(entry.height) &&
        entry.width > 0 &&
        entry.height > 0 &&
        crop.length === 4 &&
        crop.every((v) => Number.isFinite(v) && v >= 0 && v <= 1) &&
        crop[2] > 0 &&
        crop[3] > 0 &&
        crop[0] + crop[2] <= 1 &&
        crop[1] + crop[3] <= 1
      );
    }) ?? null;
  return { pill: https(item.imageUrl) ? item.imageUrl : null, box };
}

export const PHOTO_LOAD_TIMEOUT_MS = 10000;

/** Bound both headers and response body; a failed request can be retried. */
export function createMedicinePhotoLoader(
  fetcher: typeof fetch,
  timeout = PHOTO_LOAD_TIMEOUT_MS,
) {
  let cached: Promise<PhotoEntry[]> | undefined;
  return async (code: string): Promise<PhotoPair> => {
    if (!cached) {
      const controller = new AbortController();
      let timer: ReturnType<typeof setTimeout>;
      const request = (async () => {
        const response = await fetcher(photoAsset, {
          signal: controller.signal,
        });
        if (!response.ok) throw new Error("사진 목록을 불러오지 못했어요.");
        const data = await response.json();
        if (!Array.isArray(data.items))
          throw new Error("사진 목록 형식을 확인하지 못했어요.");
        return data.items as PhotoEntry[];
      })();
      const deadline = new Promise<never>((_, reject) => {
        timer = setTimeout(() => {
          controller.abort();
          reject(new Error("사진 연결 시간이 초과됐어요."));
        }, timeout);
      });
      cached = Promise.race([request, deadline])
        .finally(() => clearTimeout(timer!))
        .catch((error) => {
          cached = undefined;
          throw error;
        });
    }
    return matchMedicinePhotos(
      code,
      await cached,
      packageCatalog.items as PackageEntry[],
    );
  };
}
export const loadMedicinePhotos = createMedicinePhotoLoader((input, init) =>
  fetch(input, init),
);
