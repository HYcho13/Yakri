import { LocalizedContent } from "../localization/LocalizedContent";
import { useEffect, useState } from "react";
import {
  loadMedicinePhotos,
  PHOTO_LOAD_TIMEOUT_MS,
  type PhotoPair,
} from "./medicinePhotoRepository";

function PhotoCard({
  title,
  url,
  name,
  empty,
  crop = [0, 0, 1, 1],
  ratio = 1,
}: {
  title: string;
  url: string | null;
  name: string;
  empty: string;
  crop?: number[];
  ratio?: number;
}) {
  const [failed, setFailed] = useState(false);
  const [naturalRatio, setNaturalRatio] = useState(ratio);
  const [loaded, setLoaded] = useState(false);
  const [attempt, setAttempt] = useState(0);
  useEffect(() => {
    setFailed(false);
    setLoaded(false);
    setNaturalRatio(ratio);
  }, [url, ratio, attempt]);
  useEffect(() => {
    if (!url || loaded || failed) return;
    const timer = setTimeout(() => setFailed(true), PHOTO_LOAD_TIMEOUT_MS);
    return () => clearTimeout(timer);
  }, [url, loaded, failed, attempt]);
  return (
    <LocalizedContent>
      {
        <figure className="medicinePhotoCard">
          <figcaption>{title}</figcaption>
          <div className="medicinePhotoFrame">
            {url && !failed ? (
              <div
                className="medicinePhotoCrop"
                style={{ aspectRatio: (naturalRatio * crop[2]) / crop[3] }}
              >
                <img
                  key={`${url}-${attempt}`}
                  src={url}
                  alt={`${name} ${title}`}
                  decoding="async"
                  referrerPolicy="no-referrer"
                  onError={() => setFailed(true)}
                  onLoad={(event) => {
                    setLoaded(true);
                    if (
                      event.currentTarget.naturalWidth > 0 &&
                      event.currentTarget.naturalHeight > 0
                    )
                      setNaturalRatio(
                        event.currentTarget.naturalWidth /
                          event.currentTarget.naturalHeight,
                      );
                  }}
                  style={{
                    width: `${100 / crop[2]}%`,
                    left: `${(-100 * crop[0]) / crop[2]}%`,
                    top: `${(-100 * crop[1]) / crop[3]}%`,
                  }}
                />
              </div>
            ) : (
              <div>
                <p>{failed ? "사진을 불러오지 못했어요." : empty}</p>
                {failed && (
                  <button
                    className="smallButton"
                    onClick={() => setAttempt((value) => value + 1)}
                  >
                    {title} 다시 불러오기
                  </button>
                )}
              </div>
            )}
          </div>
        </figure>
      }
    </LocalizedContent>
  );
}

export function MedicinePhotos({ code, name }: { code: string; name: string }) {
  const [attempt, setAttempt] = useState(0);
  const [state, setState] = useState<{
    code: string;
    pair?: PhotoPair;
    error?: boolean;
  }>({ code });
  useEffect(() => {
    let active = true;
    setState({ code });
    loadMedicinePhotos(code)
      .then((pair) => {
        if (active) setState({ code, pair });
      })
      .catch(() => {
        if (active) setState({ code, error: true });
      });
    return () => {
      active = false;
    };
  }, [code, attempt]);
  const pair = state.code === code ? state.pair : undefined;
  const empty =
    state.code === code && state.error
      ? "사진 목록을 불러오지 못했어요."
      : !pair
        ? "사진 확인 중…"
        : "제공된 낱알 사진이 없어요.";
  return (
    <LocalizedContent>
      {
        <section className="medicinePhotos" aria-label="약품 사진">
          <div className="medicinePhotoGrid">
            <PhotoCard
              title="낱알 사진"
              url={pair?.pill ?? null}
              name={name}
              empty={empty}
            />
            <PhotoCard
              title="박스 사진"
              url={pair?.box?.imageUrl ?? null}
              name={name}
              empty={pair ? "확인된 박스 사진을 준비 중이에요." : empty}
              crop={pair?.box?.crop}
              ratio={pair?.box ? pair.box.width / pair.box.height : 1}
            />
          </div>
          {state.code === code && state.error && (
            <button
              className="smallButton"
              onClick={() => setAttempt((value) => value + 1)}
            >
              사진 목록 다시 불러오기
            </button>
          )}
          <p className="medicinePhotoNote">
            낱알 사진 출처: 식품의약품안전처 공식 자료. 사진만으로 약을
            식별하거나 복용하지 마세요.
          </p>
          {pair?.box && (
            <a
              href={pair.box.sourceUrl}
              target="_blank"
              rel="noopener noreferrer"
            >
              박스 사진 출처 · {pair.box.packageLabel}
            </a>
          )}
        </section>
      }
    </LocalizedContent>
  );
}
