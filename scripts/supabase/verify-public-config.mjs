import { readFile } from 'node:fs/promises';
const config = Object.fromEntries((await readFile(new URL('../../apps/pharmacy_portal/.env.local', import.meta.url),'utf8')).split(/\r?\n/).filter(line=>line.includes('=')).map(line=>{const at=line.indexOf('=');return [line.slice(0,at),line.slice(at+1)];}));
const url=config.VITE_SUPABASE_URL, key=config.VITE_SUPABASE_PUBLISHABLE_KEY;
if (!/^https:\/\/[a-z0-9]+\.supabase\.co$/.test(url||'') || !key?.startsWith('sb_publishable_')) throw new Error('New-project public client configuration required.');
const checks=[
 ['auth-health','/auth/v1/health','GET',null,200],
 ['legal-terms','/functions/v1/legal/terms?format=json','GET',null,200],
 ['unsigned-consent','/functions/v1/consent-evidence','POST',{},401],
 ['unsigned-account-delete','/functions/v1/delete-account','POST',{},401],
 ['public-pharmacy-count','/rest/v1/rpc/count_nearby_participating_pharmacies','POST',{requested_latitude:0,requested_longitude:0,requested_radius_meters:1000},200],
];
for (const [name,path,method,data,expected] of checks) {
 const result=await fetch(url+path,{method,headers:{apikey:key,'Content-Type':'application/json'},...(data?{body:JSON.stringify(data)}:{}),signal:AbortSignal.timeout(20000)});
 if(result.status!==expected) throw new Error(`${name}: expected ${expected}, received ${result.status}`);
 console.log(`${name}: ${result.status}`);
}
