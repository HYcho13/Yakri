import http from "node:http";
import { spawn } from "node:child_process";
import { mkdtemp, readFile, writeFile } from "node:fs/promises";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import os from "node:os";
const app = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const sample = resolve(
  process.argv[2] ?? join(app, "../../data/samples/printed_inventory_20261117"),
);
const served = [];
const server = http.createServer(async (req, res) => {
  try {
    const route = new URL(req.url, "http://localhost").pathname;
    if (route === "/") {
      res.setHeader("Content-Type", "text/html");
      res.end(
        '<!DOCTYPE html><html><body>OCR runtime test<script src="/tesseract.min.js"></script></body></html>',
      );
      return;
    }
    const path = route === "/tesseract.min.js"
      ? join(app, "node_modules/tesseract.js/dist/tesseract.min.js")
      : route.startsWith("/ocr/")
      ? join(app, "public", route)
      : route.startsWith("/sample/")
      ? join(sample, route.slice(8))
      : null;
    if (!path) {
      res.writeHead(404);
      res.end();
      return;
    }
    const data = await readFile(path);
    res.setHeader(
      "Content-Type",
      path.endsWith(".wasm")
        ? "application/wasm"
        : path.endsWith(".js")
        ? "application/javascript"
        : path.endsWith(".png")
        ? "image/png"
        : "application/octet-stream",
    );
    served.push({ route, size: data.length });
    res.end(data);
  } catch {
    res.writeHead(404);
    res.end();
  }
});
await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
const port = server.address().port;
const profile = await mkdtemp(join(os.tmpdir(), "yakri-ocr-headless-"));
const chrome = spawn(
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
  [
    "--headless=new",
    "--disable-gpu",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-background-networking",
    "--remote-debugging-port=0",
    `--user-data-dir=${profile}`,
    "about:blank",
  ],
  { stdio: ["ignore", "ignore", "pipe"] },
);
let stderr = "";
chrome.stderr.on("data", (chunk) => {
  stderr += chunk.toString();
});
const timeout = setTimeout(() => {
  chrome.kill("SIGTERM");
  server.close();
  console.error("Browser smoke timeout", stderr.slice(-400));
  process.exit(1);
}, 45000);
let socket;
try {
  let debugPort;
  for (let n = 0; n < 80; n++) {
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
  if (!debugPort) throw Error("No CDP port " + stderr.slice(-300));
  const target = await (await fetch(
    `http://127.0.0.1:${debugPort}/json/new?${
      encodeURIComponent(`http://127.0.0.1:${port}/`)
    }`,
    { method: "PUT" },
  )).json();
  socket = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((resolve, reject) => {
    socket.onopen = resolve;
    socket.onerror = reject;
  });
  let sequence = 0;
  const pending = new Map();
  socket.onmessage = (event) => {
    const reply = JSON.parse(event.data);
    const waiter = pending.get(reply.id);
    if (waiter) {
      pending.delete(reply.id);
      reply.error
        ? waiter.reject(Error(JSON.stringify(reply.error)))
        : waiter.resolve(reply.result);
    }
  };
  const call = (method, params = {}) =>
    new Promise((resolve, reject) => {
      const id = ++sequence;
      pending.set(id, { resolve, reject });
      socket.send(JSON.stringify({ id, method, params }));
    });
  await call("Runtime.enable");
  const { result, exceptionDetails } = await call("Runtime.evaluate", {
    expression:
      `(async()=>{while(!window.Tesseract)await new Promise(r=>setTimeout(r,25));const worker=await Tesseract.createWorker(['kor','eng'],1,{workerPath:location.origin+'/ocr/worker.min.js',langPath:location.origin+'/ocr',corePath:location.origin+'/ocr/',workerBlobURL:false,cacheMethod:'none'});try{await worker.setParameters({tessedit_pageseg_mode:Tesseract.PSM.AUTO,preserve_interword_spaces:'1'});const rows=[];for(const file of ['public_template_print.png','synthetic_stock_print.png']){const image=await(await fetch('/sample/'+file)).blob();const bitmap=await createImageBitmap(image);const dimensions=[bitmap.width,bitmap.height];bitmap.close();const {data}=await worker.recognize(image);rows.push({file,dimensions,text:data.text});}document.body.textContent='OCR completed';return {browser:navigator.userAgent,rows};}finally{await worker.terminate();}})()`,
    awaitPromise: true,
    returnByValue: true,
  });
  if (exceptionDetails) throw Error(JSON.stringify(exceptionDetails));
  await writeFile(
    join(sample, "browser_ocr_runtime.json"),
    JSON.stringify(
      {
        ...result.value,
        served,
        scope:
          "Isolated Chrome headless actual browser Worker with same-origin local assets; no app auth, UI interaction or production backend involved",
      },
      null,
      2,
    ) + "\n",
  );
  if (!result.value?.rows?.[1]?.text?.includes("QA-PRINT-001")) {
    throw Error("Expected OCR control code missing");
  }
  console.log(
    JSON.stringify(
      {
        browser: result.value.browser,
        files: result.value.rows.map((row) => ({
          file: row.file,
          chars: row.text.length,
        })),
        served,
      },
      null,
      2,
    ),
  );
} finally {
  clearTimeout(timeout);
  socket?.close();
  chrome.kill("SIGTERM");
  server.close();
}
