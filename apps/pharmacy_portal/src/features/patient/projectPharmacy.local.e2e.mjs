// Local-only isolated Chrome + local GoTrue/PostgREST; synthetic fixtures only.
import { createServer } from "vite";
import { spawn } from "node:child_process";
import { mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import os from "node:os";
const dir = dirname(fileURLToPath(import.meta.url)),
  root = resolve(dir, "../../..");
const fixture = JSON.parse(
  await readFile("/private/tmp/yakri-web-idem-fixture.json", "utf8"),
);
const status = JSON.parse(
  await readFile("/private/tmp/yakri-web-idem-local-status.json", "utf8"),
);
const endpoint = status.API_URL;
if (
  !["localhost", "127.0.0.1"].includes(new URL(endpoint).hostname) ||
  fixture.accounts.some((a) => !a.email.endsWith("@example.invalid"))
) throw Error("Local synthetic fixtures only");
const entry = join(dir, "__project_local_qa_entry.ts");
const entrySource =
  `import { createClient } from '@supabase/supabase-js';\nimport { SupabaseProjectPharmacyRepository } from './projectPharmacyRepository';\n(globalThis as any).qa = { async connect(config: any) { const client=createClient(config.url,config.key,{auth:{persistSession:false,autoRefreshToken:false}}); const {error}=await client.auth.signInWithPassword({email:config.email,password:config.password}); if(error) throw Error('Local auth failed'); this.client=client;this.repo=new SupabaseProjectPharmacyRepository(client); }, async send(pharmacy: string, code: string) {return this.repo.send(pharmacy,{productCode:code,displayName:'QA synthetic medicine',ingredientName:null,dosageForm:null,strength:null,manufacturer:null});}, async visibleIds(pharmacy: string) {const {data,error}=await this.client.from('demo_inquiries').select('id').eq('pharmacy_id',pharmacy);if(error)throw Error('Local query failed');return data.map((r: any)=>r.id);} };`;
await writeFile(entry, entrySource, { mode: 0o600, flag: "wx" });
const server = await createServer({
  root,
  appType: "custom",
  configFile: join(root, "vite.config.ts"),
  server: { host: "127.0.0.1", port: 0, strictPort: false },
});
server.middlewares.use("/__project_qa", (_req, res) => {
  res.setHeader("Content-Type", "text/html");
  res.end(
    '<!doctype html><script type="module" src="/src/features/patient/__project_local_qa_entry.ts"></script>',
  );
});
await server.listen();
const port = server.httpServer.address().port;
const profile = await mkdtemp(join(os.tmpdir(), "yakri-project-local-e2e-"));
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
const sockets = [];
const timer = setTimeout(() => {
  chrome.kill("SIGTERM");
  console.error("Local QA timeout");
  process.exit(1);
}, 100000);
function assert(x, message) {
  if (!x) throw Error(message);
}
try {
  let debugPort;
  for (let n = 0; n < 100; n++) {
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
  assert(debugPort, "Chrome unavailable");
  async function tab(account) {
    const target = await (await fetch(
      `http://127.0.0.1:${debugPort}/json/new?${
        encodeURIComponent(`http://127.0.0.1:${port}/__project_qa`)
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
    const wait = new Map();
    ws.onmessage = (e) => {
      const msg = JSON.parse(e.data);
      const w = wait.get(msg.id);
      if (w) {
        wait.delete(msg.id);
        msg.error ? w.reject(Error("CDP error")) : w.resolve(msg.result);
      }
    };
    const call = (method, params = {}) =>
      new Promise((r, j) => {
        let id = ++seq;
        wait.set(id, { resolve: r, reject: j });
        ws.send(JSON.stringify({ id, method, params }));
      });
    const evalJS = async (expression) => {
      const result = await call("Runtime.evaluate", {
        expression,
        awaitPromise: true,
        returnByValue: true,
      });
      if (result.exceptionDetails) {
        throw Error(
          result.exceptionDetails.exception?.description?.split("\n")[0] ??
            "Browser execution failed",
        );
      }
      return result.result.value;
    };
    for (let n = 0; n < 100; n++) {
      if (await evalJS('typeof qa !== "undefined"')) break;
      await new Promise((r) => setTimeout(r, 100));
    }
    const config = {
      url: endpoint,
      key: status.ANON_KEY,
      email: account.email,
      password: account.password,
    };
    await evalJS(`qa.connect(${JSON.stringify(config)})`);
    return { call, evalJS, config };
  }
  const [a, b] = await Promise.all([
    tab(fixture.accounts[0]),
    tab(fixture.accounts[0]),
  ]);
  await a.evalJS(
    `(()=>{const original=qa.client.rpc.bind(qa.client);let drop=true;qa.client.rpc=(name,args)=>{const r=original(name,args);if(name==='create_project_inquiry_v2'&&drop){drop=false;return Promise.resolve(r).then(result=>{if(result.error)throw Error('RPC rejected');window.lostId=result.data.id;throw Error('simulated response loss')})}return r}})()`,
  );
  const ph = JSON.stringify(fixture.pharmacy),
    code = JSON.stringify(fixture.code);
  const lost = await a.evalJS(
    `(async()=>{try{await qa.send(${ph},${code});return false}catch{return !!window.lostId}})()`,
  );
  assert(lost, "Response loss simulation failed");
  const first = await a.evalJS("window.lostId");
  const recovered = await b.evalJS(`qa.send(${ph},${code})`);
  assert(recovered.id === first, "Lost-response retry duplicated request");
  const before = await b.evalJS(`qa.visibleIds(${ph})`);
  assert(
    before.length === 1 && before[0] === first,
    "Expected one user-owned record",
  );
  await b.evalJS(
    `qa.repo.acknowledge(${JSON.stringify(first)},${
      JSON.stringify(fixture.accounts[0].id)
    })`,
  );
  const [raceA, raceB] = await Promise.all([
    a.evalJS(`qa.send(${ph},${code})`),
    b.evalJS(`qa.send(${ph},${code})`),
  ]);
  assert(
    raceA.id === raceB.id && raceA.id !== first,
    "Concurrent browser tabs created duplicates",
  );
  const after = await a.evalJS(`qa.visibleIds(${ph})`);
  assert(after.length === 2, "Expected two distinct acknowledged intents");
  await a.evalJS(
    `qa.repo.acknowledge(${JSON.stringify(raceA.id)},${
      JSON.stringify(fixture.accounts[0].id)
    })`,
  );
  await a.evalJS(
    `(()=>{const original=qa.client.rpc.bind(qa.client);let switched=false;qa.client.rpc=(name,args)=>{const r=original(name,args);if(name==='create_project_inquiry_v2'&&!switched){switched=true;return Promise.resolve(r).then(async response=>{if(response.error)throw Error('RPC rejected');window.switchedId=response.data.id;const {error}=await qa.client.auth.signInWithPassword(${
      JSON.stringify({
        email: fixture.accounts[1].email,
        password: fixture.accounts[1].password,
      })
    });if(error)throw Error('Local auth switch failed');return response})}return r}})()`,
  );
  const suppressed = await a.evalJS(
    `(async()=>{try{await qa.send(${ph},${code});return false}catch{return !!window.switchedId}})()`,
  );
  assert(suppressed, "Account switch did not suppress old result");
  const switchedId = await a.evalJS("window.switchedId");
  await a.evalJS(
    `qa.connect(${
      JSON.stringify({
        url: endpoint,
        key: status.ANON_KEY,
        email: fixture.accounts[0].email,
        password: fixture.accounts[0].password,
      })
    })`,
  );
  const restored = await a.evalJS(`qa.send(${ph},${code})`);
  assert(
    restored.id === switchedId,
    "Account switch lost original pending request",
  );
  const c = await tab(fixture.accounts[1]);
  const other = await c.evalJS(`qa.send(${ph},${code})`);
  assert(
    other.id !== first && other.id !== raceA.id,
    "Different account returned foreign record",
  );
  const visible = await c.evalJS(`qa.visibleIds(${ph})`);
  assert(
    visible.length === 1 && visible[0] === other.id,
    "RLS leaked other account inquiries",
  );
  const result = {
    local_synthetic_only: true,
    real_gotrue: true,
    real_project_v2_rpc: true,
    simulated_lost_response_retry_same_inquiry: true,
    cross_tab_concurrent_same_inquiry: true,
    other_account_isolated: true,
    account_switch_after_commit_suppressed_and_recovered: true,
    real_browser: true,
    displayed_ui: false,
  };
  await writeFile(
    join(root, "../../output/qa/web_project_idempotency_20261117.json"),
    JSON.stringify(result, null, 2) + "\n",
  );
  console.log(JSON.stringify(result));
} finally {
  clearTimeout(timer);
  for (const ws of sockets) ws.close();
  if (chrome.exitCode === null) {
    const exited = new Promise((r) => chrome.once("exit", r));
    chrome.kill("SIGTERM");
    await exited;
  }
  await server.close();
  await rm(profile, {
    recursive: true,
    force: true,
    maxRetries: 5,
    retryDelay: 100,
  });
  await rm(entry, { force: true });
}
