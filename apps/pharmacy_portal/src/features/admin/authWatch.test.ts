import { expect,it,vi } from 'vitest';
import type { SupabaseClient } from '@supabase/supabase-js';
import { SupabaseAdminReviewRepository } from './adminReviewRepository';
import { SupabaseDemoRepository } from '../demo/demoRepository';
for(const role of ['admin','inbox']) it(`${role}: repeated same-account SIGNED_IN does not restart loading`,()=>{
 let callback:(event:string,session:{user:{id:string}}|null)=>void=()=>{};
 const client={auth:{onAuthStateChange:(cb:typeof callback)=>{callback=cb;return {data:{subscription:{unsubscribe:()=>{}}}};}}} as unknown as SupabaseClient;
 const repo=role==='admin'?new SupabaseAdminReviewRepository(client):new SupabaseDemoRepository(client);
 const listener=vi.fn();repo.watchAuth(listener);
 callback('INITIAL_SESSION',{user:{id:'one'}});callback('SIGNED_IN',{user:{id:'one'}});callback('SIGNED_IN',{user:{id:'one'}});expect(listener).not.toHaveBeenCalled();
 callback('SIGNED_IN',{user:{id:'two'}});expect(listener).toHaveBeenCalledTimes(1);
 callback('SIGNED_OUT',null);expect(listener).toHaveBeenCalledTimes(2);
});
