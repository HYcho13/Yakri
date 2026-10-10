import { createHandler, imageUrl, plainText, searchEfficacy } from "./search.ts";

function assert(value: unknown, message = "assertion failed"): asserts value {
  if (!value) throw new Error(message);
}
const row = (id: string, name: string, efficacy = "두통, 치통") => ({
  itemSeq: id,
  itemName: name,
  entpName: "검증용 업체",
  efcyQesitm: efficacy,
  atpnQesitm: "주의사항",
  updateDe: "2026-09-26",
});
function response(items: unknown[], totalCount = items.length) {
  return Response.json({
    header: { resultCode: "00" },
    body: { items, totalCount },
  });
}

Deno.test("keyword is confined to efficacy; HTML removed; full result sorted", async () => {
  let calls = 0;
  const fetcher: typeof fetch = async (input) => {
    const url = new URL(String(input));
    assert(url.searchParams.get("efcyQesitm") === "두통");
    assert(url.searchParams.get("serviceKey") === "secret+key=");
    calls++;
    return calls === 1
      ? response([row("1", "하 테스트"), row("2", "두통 제품명", "변비")], 3)
      : response([row("3", "가 테스트", "<p>두통&#32;완화</p>")], 3);
  };
  const result = await searchEfficacy("두통", "secret%2Bkey%3D", fetcher);
  assert(calls === 2);
  assert(result.items.length === 2);
  assert(result.items[0].itemSeq === "3");
  assert(result.items[0].efficacy === "두통 완화");
  assert(result.items[0].precautions === "주의사항");
});

Deno.test("upstream errors, truncated and changing result totals fail closed", async () => {
  for (
    const fetcher of [
      async () => Response.json({ header: { resultCode: "30" } }),
      async () => response([], 1),
    async () => response([], 2001),
      async () => response([row("1", "테스트")], 0),
    ]
  ) {
    let failed = false;
    try {
      await searchEfficacy("두통", "secret", fetcher);
    } catch {
      failed = true;
    }
    assert(failed);
  }
});

Deno.test("unsupported input never reaches upstream; absent key is explicit", async () => {
  let calls = 0;
  const handler = createHandler(undefined, async () => {
    calls++;
    return response([]);
  });
  assert(
    (await handler(new Request("https://example.test/?symptom=진단")))
      .status === 400,
  );
  const result = await handler(
    new Request("https://example.test/?symptom=두통"),
  );
  assert(result.status === 503);
  assert((await result.json()).code === "not_configured");
  assert(calls === 0);
});

Deno.test("cache and concurrent coalescing avoid duplicate upstream calls", async () => {
  let calls = 0;
  const handler = createHandler("secret", async () => {
    calls++;
    return response([row("1", "테스트")]);
  });
  const request = () => new Request("https://example.test/?symptom=두통");
  const results = await Promise.all([handler(request()), handler(request())]);
  assert(results.every((result) => result.status === 200));
  await handler(request());
  assert(calls === 1);
});

Deno.test("empty success and source failure are distinguished without key leakage", async () => {
  const empty = createHandler("secret", async () => response([]));
  const ok = await empty(new Request("https://example.test/?symptom=두통"));
  assert(ok.status === 200 && (await ok.json()).items.length === 0);
  const failure = createHandler("secret", async () => {
    throw new Error("secret");
  });
  const failed = await failure(
    new Request("https://example.test/?symptom=두통"),
  );
  assert(failed.status === 503 && !(await failed.text()).includes("secret"));
  assert(plainText("<p>주의 &amp; 확인</p>") === "주의 & 확인");
});

Deno.test("image variants deduplicate but conflicting medical information fails", async () => {
  const original = row("1", "검증용 제품");
  const result = await searchEfficacy("두통", "secret", async () =>
    response([
      { ...original, itemImage: "image-a" },
      { ...original, itemImage: "image-b" },
    ]));
  assert(result.items.length === 1);
  let failed = false;
  try {
    await searchEfficacy("두통", "secret", async () =>
      response([
        original,
        { ...original, atpnQesitm: "다른 주의사항" },
      ]));
  } catch {
    failed = true;
  }
  assert(failed);
});

Deno.test("images allow official MFDS URLs only and preserve missing images", () => {
  assert(imageUrl("http://nedrug.mfds.go.kr/pbp/cmn/itemImageDownload/123") === "https://nedrug.mfds.go.kr/pbp/cmn/itemImageDownload/123");
  for (const value of [null, "", "https://other.test/a", "https://nedrug.mfds.go.kr.other.test/a", "https://user:pass@nedrug.mfds.go.kr/a", "file:///a"]) assert(imageUrl(value) === "");
});

Deno.test("all grouped efficacy keywords are accepted and filtered without inference", async () => {
  const terms = ["두통", "치통", "근육통", "생리통", "속쓰림", "변비", "발열", "콧물", "코막힘", "기침", "가래", "인후통", "소화불량", "복부팽만", "설사", "재채기", "가려움", "벌레 물림", "멀미", "구내염"];
  const handler = createHandler("test-key", async (input) => {
    const term = new URL(String(input)).searchParams.get("efcyQesitm")!;
    return response([row("1", "검증 품목", `${term} 완화`), row("2", "검색어만 있는 이름", "관계없는 효능")]);
  });
  for (const term of terms) {
    const result = await handler(new Request(`https://example.test/?symptom=${encodeURIComponent(term)}`));
    assert(result.status === 200, term);
    const body = await result.json();
    assert(body.symptom === term && body.items.length === 1 && body.items[0].efficacy.includes(term));
  }
});
