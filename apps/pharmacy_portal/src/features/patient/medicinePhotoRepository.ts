import photoAsset from '../../../../patient_app/assets/data/medicine_photos.json?url';
import packageAsset from '../../../../patient_app/assets/data/medicine_package_photos.json?url';

export type PhotoEntry = { itemSeq: string; name: string; insuranceCodes: string[]; imageUrl: string };
export type PackageEntry = { itemSeq: string; imageUrl: string; sourceUrl: string; rightsEvidence: string; reviewedAt: string; packageLabel: string; width: number; height: number; crop?: number[] };
export type PhotoPair = { pill: string | null; box: PackageEntry | null };

function https(value: string) {
  try { const url = new URL(value); return url.protocol === 'https:' && !url.username && !url.password; } catch { return false; }
}

export function matchMedicinePhotos(code: string, items: PhotoEntry[], packages: PackageEntry[]): PhotoPair {
  const matches = items.filter((item) => item.itemSeq === code || item.insuranceCodes.includes(code));
  if (matches.length !== 1) return { pill: null, box: null };
  const item = matches[0];
  const box = packages.find((entry) => {
    const crop = entry.crop ?? [0, 0, 1, 1];
    return entry.itemSeq === item.itemSeq && https(entry.imageUrl) && https(entry.sourceUrl) &&
      entry.rightsEvidence?.trim() && entry.packageLabel?.trim() && /^\d{4}-\d{2}-\d{2}$/.test(entry.reviewedAt) &&
      Number.isInteger(entry.width) && Number.isInteger(entry.height) && entry.width > 0 && entry.height > 0 &&
      crop.length === 4 && crop.every((v) => Number.isFinite(v) && v >= 0 && v <= 1) &&
      crop[2] > 0 && crop[3] > 0 && crop[0] + crop[2] <= 1 && crop[1] + crop[3] <= 1;
  }) ?? null;
  return { pill: https(item.imageUrl) ? item.imageUrl : null, box };
}

let cached: Promise<{ items: PhotoEntry[]; packages: PackageEntry[] }> | undefined;
export async function loadMedicinePhotos(code: string): Promise<PhotoPair> {
  cached ??= Promise.all([fetch(photoAsset), fetch(packageAsset)]).then(async ([photos, packages]) => {
    if (!photos.ok || !packages.ok) throw new Error('사진 목록을 불러오지 못했어요.');
    return { items: (await photos.json()).items as PhotoEntry[], packages: (await packages.json()).items as PackageEntry[] };
  }).catch((error) => { cached = undefined; throw error; });
  const data = await cached;
  return matchMedicinePhotos(code, data.items, data.packages);
}
