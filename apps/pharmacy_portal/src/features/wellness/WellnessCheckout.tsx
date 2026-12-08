import { useState } from "react";

export type WellnessTrack = "exam" | "skin";
type Language = "ko" | "en";
type Product = {
  id: string;
  track: WellnessTrack;
  name: Record<Language, string>;
  price: number;
};
const products: readonly Product[] = [
  { id: "energy-gel", track: "exam", name: { ko: "포도 에너지젤", en: "Grape energy gel" }, price: 2500 },
  { id: "oat-snack", track: "exam", name: { ko: "오트 간식", en: "Oat snack" }, price: 1800 },
  { id: "moisturizer", track: "skin", name: { ko: "보습 크림", en: "Moisturizer" }, price: 12000 },
  { id: "sunscreen", track: "skin", name: { ko: "데일리 선크림", en: "Daily sunscreen" }, price: 15000 },
];

type Receipt = {
  items: { product: Product; quantity: number }[];
  total: number;
};

export function WellnessCheckout({ track, language }: {
  track?: WellnessTrack;
  language: Language;
}) {
  const [cart, setCart] = useState<Record<string, number>>({});
  const [review, setReview] = useState(false);
  const [failed, setFailed] = useState(false);
  const [receipt, setReceipt] = useState<Receipt>();
  const en = language === "en";
  const currency = new Intl.NumberFormat(language, { style: "currency", currency: "KRW" });
  const items = products.flatMap(product => {
    const quantity = cart[product.id] ?? 0;
    return quantity ? [{ product, quantity }] : [];
  });
  const total = items.reduce((sum, { product, quantity }) => sum + product.price * quantity, 0);

  function adjust(id: string, difference: number) {
    setCart(current => ({
      ...current,
      [id]: Math.max(0, Math.min(20, (current[id] ?? 0) + difference)),
    }));
  }

  function finishPayment() {
    if (!review || !items.length) return;
    setReceipt({ items, total });
    setCart({});
    setReview(false);
    setFailed(false);
  }

  return (
    <section className="introProblem shopCollection shopCheckout" aria-labelledby="shop-demo-title">
      <div className="shopCollectionHeader">
        <h2 id="shop-demo-title">{en ? "Try a sample order" : "주문 체험"}</h2>
        <p>{en ? "Sample products and prices. You won't be charged." : "시연용 상품과 가격입니다. 실제 요금은 청구되지 않아요."}</p>
      </div>
      {!review && (
        <ul className="shopCheckoutProducts">
          {products.filter(product => !track || product.track === track).map(product => (
            <li key={product.id}>
              <div>
                <h3>{product.name[language]}</h3>
                <span>{currency.format(product.price)}</span>
              </div>
              <button type="button" disabled={(cart[product.id] ?? 0) >= 20}
                aria-label={en ? `Add ${product.name.en}` : `${product.name.ko} 담기`}
                onClick={() => { setReceipt(undefined); adjust(product.id, 1); }}>
                {en ? "Add" : "담기"}
              </button>
            </li>
          ))}
        </ul>
      )}
      <div className="shopOrder">
        <h3>{receipt ? (en ? "Sample order complete" : "테스트 주문 완료") : review ?
          (en ? "Review order" : "주문 확인") : (en ? "Cart" : "장바구니")}</h3>
        {!(receipt || items.length) && <p>{en ? "Add a product to start." : "체험할 상품을 담아 주세요."}</p>}
        <ul>
          {(receipt?.items ?? items).map(({ product, quantity }) => (
            <li key={product.id}>
              <span>{product.name[language]} × {quantity}</span>
              {!review && !receipt && (
                <button type="button" aria-label={en ? `Remove one ${product.name.en}` : `${product.name.ko} 1개 빼기`}
                  onClick={() => adjust(product.id, -1)}>{en ? "Remove one" : "1개 빼기"}</button>
              )}
            </li>
          ))}
        </ul>
        {(items.length > 0 || receipt) && <p className="shopTotal" aria-live="polite">
          {en ? "Total" : "합계"} {currency.format(receipt?.total ?? total)}
        </p>}
        {receipt && <p role="status">{en ? "Test payment approved." : "테스트 결제가 승인되었어요."}</p>}
        {failed && <p role="alert">{en ? "Test payment failed. The cart is saved." : "테스트 결제가 실패했어요. 담은 상품을 유지합니다."}</p>}
        {review ? (
          <div className="shopOrderActions">
            <button type="button" onClick={() => { setReview(false); setFailed(false); }}>{en ? "Edit cart" : "장바구니 수정"}</button>
            {!failed && <button type="button" onClick={() => setFailed(true)}>{en ? "Simulate decline" : "실패 시연"}</button>}
            <button type="button" className="shopPrimary" onClick={finishPayment}>
              {failed ? (en ? "Retry test payment" : "테스트 결제 다시 시도") : (en ? "Approve test payment" : "테스트 결제 승인")}
            </button>
          </div>
        ) : items.length > 0 && (
          <button type="button" className="shopPrimary" onClick={() => setReview(true)}>{en ? "Review order" : "주문 확인"}</button>
        )}
      </div>
    </section>
  );
}
