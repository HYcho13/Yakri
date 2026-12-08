import "./wellness-page.css";
import { useWebsiteLanguage } from "../features/localization/websiteLanguage";

import { WellnessCheckout, type WellnessTrack } from "../features/wellness/WellnessCheckout";

const copy = {
  exam: {
    ko: {
      title: "수험생",
      intro: "공부 중 간단히 챙길 수 있는 식품의 표시사항을 살펴보세요.",
      cards: [
        ["에너지젤", "한 포의 양, 당류와 카페인 표시를 확인해요."],
        ["음료와 간식", "영양정보와 원재료, 알레르기 표시를 비교해요."],
        ["건강기능식품", "건강기능식품 표시와 섭취 시 주의사항을 확인해요."],
      ],
      note: "식품과 건강기능식품은 의약품과 구분해서 안내합니다.",
    },
    en: {
      title: "Exam season",
      intro: "Check the labels on foods and snacks for your study breaks.",
      cards: [
        ["Energy gels", "Check the serving size, sugars and caffeine on the label."],
        ["Drinks and snacks", "Compare nutrition facts, ingredients and allergens."],
        ["Functional foods", "Check the product labeling and intake precautions."],
      ],
      note: "Food and functional foods are listed separately from medicines.",
    },
  },
  skin: {
    ko: {
      title: "피부케어",
      intro: "스킨케어 제품의 표시사항을 확인하고, 처방받은 약은 별도의 약품 검색에서 찾아보세요.",
      cards: [
        ["보습·세정", "제품의 용도와 전성분, 사용 시 주의사항을 확인해요."],
        ["자외선 차단", "표시된 차단 지수와 사용 방법을 확인해요."],
        ["더모코스메틱", "화장품으로 표시된 제품의 전성분과 사용 부위를 확인해요."],
      ],
      note: "피부과에서 받은 처방약은 이름으로 검색해 약국에 문의할 수 있어요.",
    },
    en: {
      title: "Skin care",
      intro: "Check cosmetic product labels and use medicine search for prescriptions you already have.",
      cards: [
        ["Moisturizing and cleansing", "Check the intended use, ingredients and precautions."],
        ["Sun protection", "Check the stated protection ratings and directions."],
        ["Dermocosmetics", "Check the ingredients and application areas on cosmetic labels."],
      ],
      note: "Search for a medicine you were prescribed by name, then inquire with a pharmacy.",
    },
  },
} as const;

export function WellnessPage({ track }: { track?: WellnessTrack }) {
  const { language } = useWebsiteLanguage();
  const en = language === "en";
  const locale = en ? "en" : "ko";
  const tracks: readonly WellnessTrack[] = track ? [track] : ["exam", "skin"];
  return (
    <main className="introExperience shopExperience">
      <section className="introHero shopHero" aria-labelledby="shop-title">
        <div className="introHeroTop">
          <span>YAKRI / WELLNESS</span>
          <span>{en ? "Food & skin care" : "식품 · 피부케어"}</span>
        </div>
        <div className="shopHeroGrid">
          <div className="shopHeroCopy">
            <h1 id="shop-title">{en ? "Wellness products" : "생활케어 상품"}</h1>
            <p>{en
              ? "Explore foods for study breaks and everyday skin care products."
              : "공부 중 챙길 식품과 일상에 맞는 피부케어 제품을 살펴보세요."}</p>
            <nav aria-label={en ? "Product categories" : "상품 분류"} className="shopCategories">
              <a href="#/products" aria-current={!track ? "page" : undefined}>{en ? "All" : "전체"}</a>
              <a href="#/exam" aria-current={track === "exam" ? "page" : undefined}>{en ? "Exam season" : "수험생"}</a>
              <a href="#/skin-care" aria-current={track === "skin" ? "page" : undefined}>{en ? "Skin care" : "피부케어"}</a>
            </nav>
          </div>
          <img className="shopHeroImage" src="/images/wellness-products.webp" width="1152" height="864" alt=""
            decoding="async" />
        </div>
      </section>
      <WellnessCheckout track={track} language={locale} />
      {tracks.map(kind => {
        const item = copy[kind][locale];
        return <section key={kind} aria-labelledby={`shop-${kind}`} className="introProblem shopCollection">
          <div className="shopCollectionHeader">
            <h2 id={`shop-${kind}`}>{item.title}</h2>
            <p>{item.intro}</p>
          </div>
          <div className="shopProductRows">
            {item.cards.map(([title, detail]) => <article key={title}>
              <h3>{title}</h3><p>{detail}</p>
            </article>)}
          </div>
          <p className="shopCollectionNote">{item.note}</p>
          {kind === "skin" && <a className="introHeroCta shopPrescriptionLink" href="#/web?view=patient">
            {en ? "Search for a prescribed medicine" : "처방받은 약 찾아보기"} <span aria-hidden="true">↗</span>
          </a>}
        </section>;
      })}
    </main>
  );
}
