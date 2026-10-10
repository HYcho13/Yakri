import { createHandler, type VerificationStore } from "./verify.ts";
const input = {
  email: "test@example.com",
  pharmacy_name: "테스트 약국",
  address: "테스트 주소",
  business_number: "1234567890",
  representative_name: "테스트 대표",
  opened_on: "20000101",
  accepted_collection_consent: true,
};
function assert(value: unknown, message = "assertion failed"): asserts value {
  if (!value) throw new Error(message);
}
function fixture(
  options: {
    match?: boolean;
    reserved?: boolean;
    valid?: string;
    state?: string;
    echo?: string;
    throwFetch?: boolean;
    key?: string;
  } = {},
) {
  let calls = 0, records = 0;
  const store: VerificationStore = {
    reserve: async () => options.reserved ?? true,
    match: async () => options.match === false ? null : "pharmacy",
    record: async () => {
      records++;
      return "2099-01-01T00:00:00Z";
    },
  };
  const fetcher = (async (_url: unknown, init?: RequestInit) => {
    calls++;
    const data = JSON.parse(init!.body as string);
    assert(data.businesses[0].b_nm === input.pharmacy_name);
    assert(data.businesses[0].b_adr === input.address);
    if (options.throwFetch) throw new Error("private upstream content");
    return Response.json({
      status_code: "OK",
      data: [{
        b_no: options.echo ?? input.business_number,
        valid: options.valid ?? "01",
        status: {
          b_no: input.business_number,
          b_stt_cd: options.state ?? "01",
        },
      }],
    });
  }) as typeof fetch;
  const handler = createHandler(options.key ?? "test-key", store, fetcher);
  return {
    run: (body: unknown = input) =>
      handler(
        new Request("https://example.com", {
          method: "POST",
          body: JSON.stringify(body),
        }),
      ),
    counts: () => ({ calls, records }),
  };
}
Deno.test("Official identity + active pharmacy result writes only a bounded receipt", async () => {
  const f = fixture();
  const r = await f.run();
  const text = await r.text();
  assert(r.status === 200);
  assert(f.counts().records === 1);
  assert(!text.includes(input.business_number));
  assert(!text.includes(input.email));
  assert(!text.includes(input.representative_name));
  assert(!text.includes("can_respond"));
});
for (
  const [name, options, status] of [
    ["mismatch", { valid: "02" }, 422],
    ["suspended", { state: "02" }, 422],
    ["closed", { state: "03" }, 422],
    ["wrong business echo", { echo: "9999999999" }, 422],
    ["pharmacy missing", { match: false }, 422],
    ["rate limit", { reserved: false }, 429],
    ["upstream failure", { throwFetch: true }, 503],
  ] as const
) {
  Deno.test(`Reject ${name} without a receipt`, async () => {
    const f = fixture(options);
    const r = await f.run();
    assert(r.status === status);
    assert(f.counts().records === 0);
    assert(!(await r.text()).includes("private upstream"));
  });
}
Deno.test("Consent, date and number format cannot be bypassed", async () => {
  for (
    const body of [
      { ...input, accepted_collection_consent: false },
      { ...input, opened_on: "20000231" },
      { ...input, business_number: "1234" },
      { ...input, verified: true },
    ]
  ) {
    const f = fixture();
    assert((await f.run(body)).status === 422);
    assert(f.counts().calls === 0);
  }
});
Deno.test("Unconfigured lookup never returns success", async () => {
  const handler = createHandler(undefined, {
    reserve: async () => true,
    match: async () => null,
    record: async () => "",
  });
  const r = await handler(
    new Request("https://example.com", {
      method: "POST",
      body: JSON.stringify(input),
    }),
  );
  assert(r.status === 503);
});
