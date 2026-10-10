import { createHandler } from "./search.ts";

Deno.serve(createHandler(Deno.env.get("KAKAO_REST_API_KEY")));
