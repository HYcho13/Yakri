import { createPausedHandler } from "./paused.ts";

Deno.serve(createPausedHandler());
