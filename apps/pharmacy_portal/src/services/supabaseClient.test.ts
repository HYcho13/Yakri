import { afterEach, expect, it, vi } from 'vitest';
const factory=vi.hoisted(()=>vi.fn(()=>({})));
vi.mock('@supabase/supabase-js',()=>({createClient:factory}));
import { sharedSupabaseClient, withDeadline } from './supabaseClient';
afterEach(()=>vi.useRealTimers());
it('shares one Auth client across repositories with the same project',()=>{
 expect(sharedSupabaseClient('https://project.test','public-key')).toBe(sharedSupabaseClient('https://project.test','public-key'));
 expect(factory).toHaveBeenCalledTimes(1);
});
it('ends a stuck authentication wait and cleans its watchdog',async()=>{
 vi.useFakeTimers();const result=withDeadline(new Promise<void>(()=>{}),1000);
 const assertion=expect(result).rejects.toThrow('초과');await vi.advanceTimersByTimeAsync(1000);await assertion;expect(vi.getTimerCount()).toBe(0);
});
it('does not leave a timer after a successful operation',async()=>{
 vi.useFakeTimers();expect(await withDeadline(Promise.resolve('ok'))).toBe('ok');expect(vi.getTimerCount()).toBe(0);
});
