import { describe, expect, it } from 'vitest';
import { matchMedicinePhotos, type PackageEntry } from './medicinePhotoRepository';

const item = { itemSeq: '200007123', name: '테스트정', insuranceCodes: ['123456789'], imageUrl: 'https://example.com/pill.jpg' };
const box: PackageEntry = { itemSeq: item.itemSeq, imageUrl: 'https://example.com/box.jpg', sourceUrl: 'https://example.com/source', rightsEvidence: '사용 승인', reviewedAt: '2026-09-27', packageLabel: '10정 포장', width: 400, height: 300, crop: [0.1, 0, 0.8, 1] };
describe('medicine photo matching', () => {
  it('보험 코드 또는 품목 코드로 같은 약의 두 사진을 연결한다', () => {
    expect(matchMedicinePhotos('123456789', [item], [box])).toEqual({ pill: item.imageUrl, box });
    expect(matchMedicinePhotos(item.itemSeq, [item], [box]).box).toEqual(box);
  });
  it('중복 코드나 모르는 코드는 사진을 추측하지 않는다', () => {
    expect(matchMedicinePhotos('123456789', [item, { ...item, itemSeq: '200007124' }], [box])).toEqual({ pill: null, box: null });
    expect(matchMedicinePhotos('unknown', [item], [box]).pill).toBeNull();
  });
  it('다른 품목·권리 미확인·유효하지 않은 크롭 박스 사진은 제외한다', () => {
    for (const invalid of [{ ...box, itemSeq: 'other' }, { ...box, rightsEvidence: '' }, { ...box, crop: [0.8, 0, 0.8, 1] }]) {
      expect(matchMedicinePhotos(item.itemSeq, [item], [invalid]).box).toBeNull();
    }
  });
});
