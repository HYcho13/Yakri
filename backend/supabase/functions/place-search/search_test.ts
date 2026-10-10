import { createHandler, searchPlaces } from "./search.ts";

function assert(value: unknown, message = "assertion failed"): asserts value {
  if (!value) throw new Error(message);
}

Deno.test("same-name districts and stations remain distinct selectable results", async () => {
  const calls: string[] = [];
  const fetcher: typeof fetch = async (input, init) => {
    const url = new URL(String(input));
    calls.push(url.pathname);
    assert(
      new Headers(init?.headers).get("Authorization") === "KakaoAK test-key",
    );
    return Response.json({
      documents: url.pathname.endsWith("address.json")
        ? [
          {
            address_name: "경기도 성남시 중원구 은행동",
            x: "127.16",
            y: "37.46",
          },
          { address_name: "경기도 시흥시 은행동", x: "126.80", y: "37.43" },
        ]
        : [{
          place_name: "은행역",
          road_address_name: "경기도 성남시 중원구 산성대로",
          x: "127.15",
          y: "37.45",
          category_group_name: "지하철역",
        }],
    });
  };
  const items = await searchPlaces("은행동", "test-key", fetcher);
  assert(calls.length === 2);
  assert(items.length === 3);
  assert(items[0].address.includes("성남시"));
  assert(items[1].address.includes("시흥시"));
  assert(items[2].name === "은행역");
});

Deno.test("missing key and invalid input never call Kakao; upstream failures are private", async () => {
  let calls = 0;
  const fetcher: typeof fetch = async () => {
    calls++;
    throw new Error("test-key must never leak");
  };
  const missing = createHandler(undefined, fetcher);
  assert(
    (await missing(new Request("https://example.test/?query=은행동")))
      .status === 503,
  );
  const handler = createHandler("test-key", fetcher);
  assert(
    (await handler(new Request("https://example.test/?query=a"))).status ===
      400,
  );
  assert(calls === 0);
  const result = await handler(
    new Request("https://example.test/?query=은행동"),
  );
  assert(result.status === 503);
  assert(!(await result.text()).includes("test-key"));
});
