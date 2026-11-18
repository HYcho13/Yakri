// Isolated Chromium integration test: real IndexedDB, Web Locks and WebCrypto.
// Does not use a user profile, account, backend or real medicine data.
import { stripTypeScriptTypes } from "node:module";
import http from "node:http";
import { spawn } from "node:child_process";
import { mkdtemp, readFile, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
const dir = dirname(fileURLToPath(import.meta.url));
const source = stripTypeScriptTypes(
  await readFile(join(dir, "pendingProjectRequests.ts"), "utf8"),
  { mode: "strip" },
);
const server = http.createServer((req, res) => {
  if (req.url === "/module.js") {
    res.setHeader("Content-Type", "application/javascript");
    res.end(source);
    return;
  }
  res.setHeader("Content-Type", "text/html");
  res.end(
    '<!doctype html><script type="module">import {BrowserPendingProjectRequests} from "/module.js";window.Pending=BrowserPendingProjectRequests;window.ready=true;</script>',
  );
});
await new Promise((r) => server.listen(0, "127.0.0.1", r));
const port = server.address().port;
const profile = await mkdtemp(join(tmpdir(), "yakri-project-retry-"));
const chrome = spawn(
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
  [
    "--headless=new",
    "--disable-gpu",
    "--no-first-run",
    "--disable-background-networking",
    "--remote-debugging-port=0",
    `--user-data-dir=${profile}`,
    "about:blank",
  ],
  { stdio: ["ignore", "ignore", "pipe"] },
);
const errors = [];
chrome.stderr.on("data", (data) => errors.push(data.toString()));
const timer = setTimeout(() => {
  chrome.kill("SIGTERM");
  server.close();
  console.error("Chrome timeout");
  process.exit(1);
}, 90000);
const sockets = [];
function assert(value, message) {
  if (!value) throw Error(message);
}
try {
  let debugPort;
  for (let n = 0; n < 120; n++) {
    try {
      debugPort = Number(
        (await readFile(join(profile, "DevToolsActivePort"), "utf8")).split(
          "\n",
        )[0],
      );
      break;
    } catch {
      await new Promise((r) => setTimeout(r, 100));
    }
  }
  assert(debugPort, "Chrome debugging unavailable");
  async function tab() {
    const target = await (await fetch(
      `http://127.0.0.1:${debugPort}/json/new?${
        encodeURIComponent(`http://127.0.0.1:${port}/`)
      }`,
      { method: "PUT" },
    )).json();
    const ws = new WebSocket(target.webSocketDebuggerUrl);
    sockets.push(ws);
    await new Promise((r, j) => {
      ws.onopen = r;
      ws.onerror = j;
    });
    let seq = 0;
    const pending = new Map();
    ws.onmessage = (event) => {
      const msg = JSON.parse(event.data), p = pending.get(msg.id);
      if (p) {
        pending.delete(msg.id);
        msg.error
          ? p.reject(Error(JSON.stringify(msg.error)))
          : p.resolve(msg.result);
      }
    };
    const call = (method, params = {}) =>
      new Promise((r, j) => {
        const id = ++seq;
        pending.set(id, { resolve: r, reject: j });
        ws.send(JSON.stringify({ id, method, params }));
      });
    const evaluate = async (expression) => {
      const data = await call("Runtime.evaluate", {
        expression,
        awaitPromise: true,
        returnByValue: true,
      });
      if (data.exceptionDetails) throw Error(data.exceptionDetails.text);
      return data.result.value;
    };
    for (let n = 0; n < 80; n++) {
      if (await evaluate("window.ready===true")) break;
      await new Promise((r) => setTimeout(r, 100));
    }
    assert(await evaluate("window.ready===true"), "Module failed to load");
    return { call, evaluate };
  }
  const [a, b] = await Promise.all([tab(), tab()]);
  const payload =
    "({selected_pharmacy_id:'synthetic-pharmacy',medicine_items:[{displayName:'Synthetic medicine',productCode:'TEST-ONLY'}]})";
  const lost = await a.evaluate(
    `(async()=>{let captured;try{await new Pending().send('owner-a',${payload},async c=>{captured=c;throw Error('simulated response loss')})}catch{};return captured})()`,
  );
  assert(lost?.id && lost?.token, "Lost reply did not persist ID");
  await a.call("Page.reload");
  for (let n = 0; n < 100; n++) {
    if (await a.evaluate("window.ready===true")) break;
    await new Promise((r) => setTimeout(r, 100));
  }
  const replay = await a.evaluate(
    `new Pending().send('owner-a',${payload},async c=>({value:c,resultId:'receipt-a'}))`,
  );
  assert(
    replay.id === lost.id && replay.token === lost.token,
    "Reload retry did not use same credentials",
  );
  const privacy = await a.evaluate(
    `(async()=>{const req=indexedDB.open('yakri-project-inquiry-retry-v1');const db=await new Promise((r,j)=>{req.onsuccess=()=>r(req.result);req.onerror=()=>j(req.error)});const tx=db.transaction('owners');const q=tx.objectStore('owners').get('owner-a');const s=await new Promise((r,j)=>{q.onsuccess=()=>r(q.result);q.onerror=()=>j(q.error)});const dump=JSON.stringify(s);db.close();return {encrypted:!dump.includes('Synthetic medicine')&&!dump.includes('TEST-ONLY')&&!dump.includes('${lost.token}')&&!dump.includes('${lost.id}'),nonextractable:!s.encryptKey.extractable&&!s.matchKey.extractable}})()`,
  );
  assert(
    privacy.encrypted && privacy.nonextractable,
    "Plaintext or exportable key stored",
  );
  const crossPayload =
    "({selected_pharmacy_id:'parallel-pharmacy',medicine_items:[{displayName:'Concurrent fixture',productCode:'QA-2'}]})";
  const sendingA = a.evaluate(
    `new Pending().send('owner-parallel',${crossPayload},async c=>{await new Promise(r=>setTimeout(r,400));return {value:c,resultId:'receipt-parallel'}})`,
  );
  await new Promise((r) => setTimeout(r, 80));
  const sendingB = b.evaluate(
    `new Pending().send('owner-parallel',${crossPayload},async c=>({value:c,resultId:'receipt-parallel'}))`,
  );
  await new Promise((r) => setTimeout(r, 80));
  const acknowledging = a.evaluate(
    `new Pending().acknowledge('owner-parallel','receipt-parallel')`,
  );
  const [first, second] = await Promise.all([sendingA, sendingB]);
  assert(
    first.id === second.id && first.token === second.token,
    "Cross-tab collision created separate IDs",
  );
  await acknowledging;
  const afterRace = await a.evaluate(
    `new Pending().send('owner-parallel',${crossPayload},async c=>({value:c,resultId:'next'}))`,
  );
  assert(
    afterRace.id !== first.id,
    "Receipt acknowledgement did not clear the completed request",
  );
  const other = await b.evaluate(
    `new Pending().send('owner-b',${payload},async c=>({value:c,resultId:'receipt-b'}))`,
  );
  assert(other.id !== replay.id, "Accounts shared a request ID");
  await a.evaluate(`new Pending().removeAccount('owner-a')`);
  const otherAgain = await b.evaluate(
    `new Pending().send('owner-b',${payload},async c=>({value:c,resultId:'receipt-b'}))`,
  );
  assert(
    otherAgain.id === other.id && otherAgain.token === other.token,
    "Removing one account affected another",
  );
  const recovery = await a.evaluate(
    `(async()=>{const p=new Pending();const confirmed=await p.send('owner-recover',{x:'complete'},async c=>({value:c,resultId:'complete'}));let unfinished;try{await p.send('owner-recover',{x:'uncertain'},async c=>{unfinished=c;throw Error('lost')})}catch{}await p.clearUnresolved('owner-recover');const still=await p.send('owner-recover',{x:'complete'},async c=>({value:c,resultId:'complete'}));const fresh=await p.send('owner-recover',{x:'uncertain'},async c=>({value:c,resultId:'later'}));await p.acknowledge('owner-recover','complete');const afterAck=await p.send('owner-recover',{x:'complete'},async c=>({value:c,resultId:'new'}));return {completeRetained:confirmed.id===still.id,cleared:unfinished.id!==fresh.id,ackCleared:confirmed.id!==afterAck.id}})()`,
  );
  assert(
    recovery.completeRetained && recovery.cleared && recovery.ackCleared,
    "Recovery/receipt handling failed",
  );
  const accountGuard = await a.evaluate(
    `(async()=>{const p=new Pending();let pending;try{await p.send('owner-guard',{x:'unresolved'},async c=>{pending=c;throw Error('lost')})}catch{}let blocked=false;try{await p.clearUnresolved('owner-guard',async()=>false)}catch{blocked=true}const same=await p.send('owner-guard',{x:'unresolved'},async c=>({value:c,resultId:'saved'}));await p.acknowledge('owner-guard','saved',async()=>false);const still=await p.send('owner-guard',{x:'unresolved'},async c=>({value:c,resultId:'saved'}));return blocked&&pending.id===same.id&&same.id===still.id})()`,
  );
  assert(
    accountGuard === true,
    "Account switch guard cleared a pending request",
  );
  const capacity = await a.evaluate(
    `(async()=>{const p=new Pending();for(let i=0;i<100;i++){try{await p.send('owner-full',{i},async()=>{throw Error('offline')})}catch{}}let closed=false;try{await p.send('owner-full',{i:101},async()=>({value:true,resultId:'x'}))}catch{closed=true};await p.clearUnresolved('owner-full');const recovered=await p.send('owner-full',{i:101},async()=>({value:true,resultId:'x'}));return closed&&recovered})()`,
  );
  assert(capacity === true, "Capacity or recovery failed");
  const locked = await a.evaluate(
    `(async()=>{const before=Object.getOwnPropertyDescriptor(navigator,'locks');let called=false,closed=false;try{Object.defineProperty(navigator,'locks',{value:undefined,configurable:true});try{await new Pending().send('owner-x',{x:1},async()=>{called=true;return {value:true,resultId:'x'}})}catch{closed=true}}finally{if(before)Object.defineProperty(navigator,'locks',before);else delete navigator.locks}return closed&&!called})()`,
  );
  assert(locked === true, "Missing Web Locks did not fail closed");
  console.log(JSON.stringify({
    reload_retry: true,
    encrypted_nonextractable: true,
    cross_tab_same_key: true,
    ack_waits_for_queued_tab: true,
    account_isolation: true,
    account_switch_before_mutation_preserves_pending: true,
    account_deletion_isolated: true,
    explicit_recovery: true,
    capacity_100_fail_closed: true,
    missing_lock_fails_closed: true,
  }));
} finally {
  clearTimeout(timer);
  for (const s of sockets) s.close();
  if (chrome.exitCode === null) {
    const exited = new Promise((r) => chrome.once("exit", r));
    chrome.kill("SIGTERM");
    await exited;
  }
  await new Promise((r) => server.close(r));
  await rm(profile, {
    recursive: true,
    force: true,
    maxRetries: 5,
    retryDelay: 100,
  });
}
