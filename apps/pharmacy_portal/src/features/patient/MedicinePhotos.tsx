import { useEffect, useState } from 'react';
import { loadMedicinePhotos, type PhotoPair } from './medicinePhotoRepository';

function PhotoCard({ title, url, name, empty, crop = [0, 0, 1, 1], ratio = 1 }: { title: string; url: string | null; name: string; empty: string; crop?: number[]; ratio?: number }) {
  const [failed, setFailed] = useState(false);
  const [naturalRatio, setNaturalRatio] = useState(ratio);
  useEffect(() => { setFailed(false); setNaturalRatio(ratio); }, [url, ratio]);
  return <figure className="medicinePhotoCard">
    <figcaption>{title}</figcaption>
    <div className="medicinePhotoFrame">
      {url && !failed ? <div className="medicinePhotoCrop" style={{ aspectRatio: naturalRatio * crop[2] / crop[3] }}>
        <img src={url} alt={`${name} ${title}`} decoding="async" referrerPolicy="no-referrer" onError={() => setFailed(true)} onLoad={(event) => setNaturalRatio(event.currentTarget.naturalWidth / event.currentTarget.naturalHeight)} style={{ width: `${100 / crop[2]}%`, left: `${-100 * crop[0] / crop[2]}%`, top: `${-100 * crop[1] / crop[3]}%` }} />
      </div> : <p>{failed ? '사진을 불러오지 못했어요.' : empty}</p>}
    </div>
  </figure>;
}

export function MedicinePhotos({ code, name }: { code: string; name: string }) {
  const [state, setState] = useState<{ code: string; pair?: PhotoPair; error?: boolean }>({ code });
  useEffect(() => {
    let active = true;
    loadMedicinePhotos(code).then((pair) => { if (active) setState({ code, pair }); }).catch(() => { if (active) setState({ code, error: true }); });
    return () => { active = false; };
  }, [code]);
  const pair = state.code === code ? state.pair : undefined;
  const empty = state.code === code && state.error ? '사진 목록을 불러오지 못했어요.' : !pair ? '사진 확인 중…' : '제공된 낱알 사진이 없어요.';
  return <section className="medicinePhotos" aria-label="약품 사진">
    <div className="medicinePhotoGrid">
      <PhotoCard title="낱알 사진" url={pair?.pill ?? null} name={name} empty={empty} />
      <PhotoCard title="박스 사진" url={pair?.box?.imageUrl ?? null} name={name} empty={pair ? '확인된 박스 사진을 준비 중이에요.' : empty} crop={pair?.box?.crop} ratio={pair?.box ? pair.box.width / pair.box.height : 1} />
    </div>
    <p className="medicinePhotoNote">낱알 사진 출처: 식품의약품안전처 공식 자료. 사진만으로 약을 식별하거나 복용하지 마세요.</p>
    {pair?.box && <a href={pair.box.sourceUrl} target="_blank" rel="noopener noreferrer">박스 사진 출처 · {pair.box.packageLabel}</a>}
  </section>;
}
