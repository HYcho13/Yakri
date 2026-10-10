import { createClient, type SupabaseClient } from '@supabase/supabase-js';
let client: SupabaseClient | undefined;
let configuredUrl = '';
let configuredKey = '';
/** One Auth instance per project prevents competing session refreshes between pages. */
export function sharedSupabaseClient(url: string, key: string): SupabaseClient {
  if (!client || configuredUrl !== url || configuredKey !== key) {
    configuredUrl = url;
    configuredKey = key;
    client = createClient(url, key, {
      auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true },
      global: { fetch: (input, init) => {
        const timeout = AbortSignal.timeout(15000);
        const signal = init?.signal ? AbortSignal.any([init.signal, timeout]) : timeout;
        return fetch(input, { ...init, signal });
      } },
    });
  }
  return client;
}
/** Bound Auth lock waits too, not only HTTP; callers still guard late results. */
export async function withDeadline<T>(promise: Promise<T>, milliseconds = 15000): Promise<T> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  try {
    return await Promise.race([promise, new Promise<never>((_, reject) => {
      timer = setTimeout(() => reject(new Error('연결 확인 시간이 초과됐어요. 다시 시도해 주세요.')), milliseconds);
    })]);
  } finally { clearTimeout(timer); }
}
