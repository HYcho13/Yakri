import { test } from 'node:test';
import assert from 'node:assert/strict';
import { decideInventoryReply } from './decision.mjs';
const now = Date.UTC(2026,10,19,0,0,0);
const inventory = { pharmacyId:'p1', productCode:'001', source:'csv', approved:true, quantity:3, asOf:now-1000 };
const run = (overrides={}) => decideInventoryReply({enabled:true,pharmacyId:'p1',productCode:'001',inventory,now,...overrides});
test('fresh approved record is identified as a record, not a promise',()=> {const result=run();assert.equal(result.kind,'record_available');assert.match(result.message,/약국에 확인/);assert.equal(result.asOf,inventory.asOf);});
test('zero is a recorded quantity, not a claim of current absence',()=>{assert.equal(run({inventory:{...inventory,quantity:0}}).kind,'record_zero');});
test('disabled, missing, mismatched, unapproved, old, future and malformed records need review',()=>{
 const cases=[{enabled:false},{inventory:null},{inventory:{...inventory,pharmacyId:'p2'}},{inventory:{...inventory,productCode:'002'}},{inventory:{...inventory,approved:false}},{inventory:{...inventory,source:'mysql_demo'}},{inventory:{...inventory,asOf:now-86400001}},{inventory:{...inventory,asOf:now+1}},{inventory:{...inventory,quantity:-1}},{inventory:{...inventory,quantity:1.5}},{maxAgeMs:NaN}];
 for(const c of cases) assert.equal(run(c).kind,'needs_review',JSON.stringify(c));
});
