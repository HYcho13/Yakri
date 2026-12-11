import { readFile, writeFile, mkdir } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import path from "node:path";
import { loadEnv } from "../../apps/pharmacy_portal/node_modules/vite/dist/node/index.js";

const root = fileURLToPath(new URL("../../", import.meta.url));
const source = path.join(root, "apps/patient_app/assets/presentation");
const output = path.join(source, "generated");
const publicRoot = path.join(root, "apps/pharmacy_portal/public");
const read = (file) => readFile(path.join(root, file), "utf8");
const tokens = JSON.parse(await read("design/tokens/tokens.json")).presentation;
const env = loadEnv(
  "production",
  path.join(root, "apps/pharmacy_portal"),
  "VITE_",
);
const config = {
  url: (process.env.VITE_SUPABASE_URL ?? env.VITE_SUPABASE_URL)?.trim() || "",
  key:
    (
      process.env.VITE_SUPABASE_PUBLISHABLE_KEY ??
      env.VITE_SUPABASE_PUBLISHABLE_KEY
    )?.trim() || "",
};
if (config.key && !config.key.startsWith("sb_publishable_")) {
  const payload = config.key.split(".")[1];
  let anon = false;
  try {
    anon = JSON.parse(Buffer.from(payload, "base64url")).role === "anon";
  } catch {
    /* Reject nonpublic keys. */
  }
  if (!anon)
    throw new Error(
      "Use a Supabase publishable/anon key, never a server secret.",
    );
}
if (config.url && !/^https:\/\/[a-z0-9]+\.supabase\.co\/?$/.test(config.url))
  throw new Error("Invalid Supabase project URL.");
config.url = config.url.replace(/\/$/, "");
const directory = (
  await read("design/references/presentation/patient.html")
).match(/const PH=(\[[\s\S]*?\n\]);/)[1];
const common =
  "window.YakriPresentationSymbol=" +
  JSON.stringify(await read("design/logo/yakri-symbol.svg")) +
  ";\n" +
  "window.YakriPresentationPharmacies=" +
  directory +
  ";\n" +
  (
    await Promise.all(
      ["workflow.js", "repository.js", "live.js"].map((name) =>
        readFile(path.join(source, name), "utf8"),
      ),
    )
  ).join("\n");
const xlsx = await read(
  "apps/pharmacy_portal/node_modules/xlsx/dist/xlsx.full.min.js",
);
const commonCss = `
@font-face{font-family:PresentationSans;src:url('__PRESENTATION_FONT__') format('woff2');font-weight:100 900;font-display:swap}
:root{--blue:${tokens.primary};--ink:${tokens.text};--group:${tokens.group};--bg:${tokens.background};--line:${tokens.line}}
body{font-family:PresentationSans,-apple-system,BlinkMacSystemFont,system-ui,sans-serif}
button,input,select{font-family:inherit}button:focus-visible,input:focus-visible,select:focus-visible{outline:3px solid var(--blue);outline-offset:2px}
.presentationOverlay{position:fixed;inset:0;z-index:10000;display:grid;place-items:center;background:#0007;padding:20px}
.presentationDialog{max-width:480px;width:100%;max-height:90dvh;overflow:auto;background:var(--bg);color:var(--ink);border-radius:22px;padding:24px;box-sizing:border-box}
.presentationDialog label{display:grid;gap:6px;margin:14px 0}.presentationDialog input{padding:12px;border:1px solid var(--line);border-radius:10px;width:100%;box-sizing:border-box}
.presentationDialog button{margin:8px 6px 0 0;min-height:${tokens.touchTarget}px;padding:10px 16px;border:1px solid var(--line);border-radius:12px;cursor:pointer}
#dev[hidden]{display:none!important}
.presentationServerEntry{background:var(--group);overflow:auto;align-items:center;padding:24px}
.presentationServerEntry .presentationDialog{background:var(--bg);border:1px solid var(--line);border-radius:24px;padding:32px;max-height:none;box-shadow:0 16px 48px #00000008}
.presentationLoginBrand{display:flex;align-items:center;gap:8px;margin-bottom:36px}.presentationLoginBrand strong{font-size:25px;letter-spacing:-1px}.presentationLoginBrand>span:last-child{margin-left:auto;font-size:12px;color:var(--ink3)}.presentationLoginSymbol,.presentationLoginSymbol svg{display:block;width:38px;height:38px}
.presentationDialog h2{font-size:26px;letter-spacing:-1px;margin:0 0 12px;word-break:keep-all;text-wrap:balance}.presentationDialog p{font-size:14px;line-height:1.7;color:var(--ink3);word-break:keep-all}
.presentationDialog label{font-size:13px;font-weight:600;margin:20px 0}.presentationDialog input{min-height:50px;font-size:16px;background:var(--group);color:var(--ink)}
.presentationDialog button.pri{display:block;width:100%;margin-inline:0;background:var(--blue);color:white;border:0;min-height:50px;font-weight:700;font-size:15px}
.presentationDialog [role=status]:empty{display:none}.presentationDialog [role=status]{color:var(--red,#b42318)}
.presentationLoginHelp{display:block;text-align:center;font-size:12px;color:var(--ink3);line-height:1.6;margin-top:18px}
@media(max-width:480px){.presentationServerEntry{padding:16px}.presentationServerEntry .presentationDialog{padding:24px}.presentationDialog h2{font-size:24px}}
.presentationStale{opacity:.58}.presentationEnv{font-size:11px;color:var(--ink3);text-align:center;padding:2px}
@media(prefers-reduced-motion:reduce){*,*::before,*::after{animation-duration:.01ms!important;transition-duration:.01ms!important}}
`;
function script(contents) {
  return (
    "<script>" + contents.replaceAll("</script", "<\\/script") + "</script>"
  );
}
function functionBody(text, name, body) {
  const start = text.indexOf("function " + name + "(");
  if (start < 0) throw new Error("Missing reference function " + name);
  // The replaced functions end immediately before the next top-level declaration.
  const next = text.indexOf("\nfunction ", start + 1);
  if (next < 0) throw new Error("Missing next function after " + name);
  return text.slice(0, start) + body + text.slice(next);
}
for (const kind of ["patient", "terminal"]) {
  let html = await read(`design/references/presentation/${kind}.html`);
  html = html
    .replace(/<link[^>]+(?:fonts\.googleapis|preconnect)[^>]*>/g, "")
    .replace(/<script[^>]+src=[^>]+><\/script>/g, "");
  html = html
    .replace(/POS 연결됨/g, "합성 POS 연결")
    .replace(/실제 앱에서는/g, "발표 체험에서는");
  const adapter = await readFile(path.join(source, kind + ".js"), "utf8");
  html = html.replace(
    /<script>/,
    () =>
      `<style>${commonCss}</style>${script("window.YakriConfig=" + JSON.stringify(config) + ";\n" + common + "\n" + (kind === "terminal" ? xlsx : "") + "\n" + adapter)}<script>`,
  );
  // Escape editable attributes; uploaded fields are rejected if they contain markup.
  html = html.replace(
    "(function(){",
    `(function(){\nconst escapeHtml=value=>String(value??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));`,
  );
  for (const name of ["S.q", "S.em", "S.pw"])
    html = html.replaceAll("${" + name + "}", "${escapeHtml(" + name + ")}");
  if (kind === "patient") {
    html = html
      .replaceAll("식약처 기준정보", "발표용 약품 예시")
      .replaceAll(
        '<span class="mfds">공식</span>',
        '<span class="mfds">예시</span>',
      );
    html = html.replace(
      "p.d<=S.radius&&p.yak",
      "p.d<=S.radius&&p.yak&&!p.paused",
    );
    html = html
      .replaceAll(
        "${STATUS[r.s][0]}",
        "${r.expired?'응답 만료 · 재확인 필요':STATUS[r.s][0]}",
      )
      .replaceAll("r.s!=='no'&&!q.visit", "r.s!=='no'&&!r.expired&&!q.visit");
    // Mount before the first render; original timers never fabricate inquiry responses.
    const oldStart = html.indexOf("function startInquiry(){");
    const oldEnd = html.indexOf("\nfunction ", oldStart + 1);
    html =
      html.slice(0, oldStart) +
      "function startInquiry(){return connected.sendInquiry()}\n" +
      html.slice(oldEnd);
    const mount = `
const originalRender=render;
let connected;
connected=window.YakriPatient({S,PH,MEDS,PROD,go,notify,toast,render:()=>render()});
render=function(){connected.beforeRender();originalRender();connected.afterRender()};
render();
`;
    const finalRender = html.lastIndexOf("\nrender();");
    html =
      html.slice(0, finalRender) +
      "\n" +
      mount +
      html.slice(finalRender + "\nrender();".length);
    html = html.replace(
      "</head>",
      "<style>.app{padding:0}.phone{width:100%;max-width:none;height:100dvh;border-radius:0;box-shadow:none}.sbar{display:none!important}.app{height:100dvh}</style></head>",
    );
  } else {
    html = html.replaceAll("r.exp<='2026-12'", "(r.exp&&r.exp<='2026-12')");
    html = html.replace(
      "${hm(Date.now())} 반영",
      "${hm(S.up.appliedAt||Date.now())} 반영",
    );
    html = html.replaceAll("r.sug.name", "(r.sug?.name||'이 행')");
    // Native and web use the same full-size responsive terminal, without designer controls.
    html = html.replace(
      "</head>",
      "<style>#orient,#cap{display:none!important}html,body,#stage{width:100%;height:100%;overflow:hidden}#stage{padding:0;display:block}.device{position:relative!important;inset:0!important;transform:none!important;width:100%!important;height:100%!important;border-radius:0!important;box-shadow:none!important}.top{flex-wrap:wrap;height:auto;min-height:58px;padding:8px 14px;gap:6px}.top select{max-width:180px}.top h1{font-size:18px}.top .meta{display:none}</style></head>",
    );
    // Prevent extra random inquiries and the unsafe legacy CSV parser from running.
    const intervalStart = html.indexOf("/* 새 문의 도착 시뮬레이션 */");
    const intervalEnd = html.indexOf(
      "setInterval(()=>{dev.querySelectorAll('[data-due]')",
      intervalStart,
    );
    html = html.slice(0, intervalStart) + html.slice(intervalEnd);
    const fitStart = html.indexOf("function fit(){");
    const fitEnd = html.indexOf("\nfunction setOrient", fitStart);
    html =
      html.slice(0, fitStart) +
      `function fit(){S.devW=Math.min(innerWidth,innerHeight);S.devH=Math.max(innerWidth,innerHeight);S.orient=innerWidth<900?'portrait':'landscape';render()}\n` +
      html.slice(fitEnd);
    const mount = `
const originalRender=render, originalStartUpload=startUpload;
let connected=window.YakriTerminal({S,INV,INQ,MEMOS,render:()=>render(),toast,startUpload:file=>originalStartUpload(file)});
render=function(){connected.beforeRender();originalRender();connected.decorate()};
startUpload=file=>{
 const clean={...file,rows:file.rows.map(row=>file.head.map((head,i)=>window.YakriWorkflow.pii.test(head)?'':window.YakriWorkflow.safe(row[i])))};
 originalStartUpload(clean);S.up.map=window.YakriWorkflow.detect(clean.head,clean.rows);render();
};
readFile=file=>connected.readFile(file);
analyze=()=>connected.makePreview();
addEventListener('resize',fit);render();fit();
`;
    html = html.replace(
      "addEventListener('resize',fit);render();fit();",
      mount,
    );
  }
  await mkdir(output, { recursive: true });
  await writeFile(path.join(output, kind + ".html"), html);
  const browserHtml = html.replaceAll(
    "__PRESENTATION_FONT__",
    "/fonts/PretendardVariable.woff2",
  );
  for (const relative of [
    `presentation/${kind}.html`,
    `${kind === "patient" ? "app" : "terminal"}/index.html`,
  ]) {
    const target = path.join(publicRoot, relative);
    await mkdir(path.dirname(target), { recursive: true });
    await writeFile(target, browserHtml);
  }
}
let workflow = await read("design/references/presentation/workflow.html");
workflow = workflow.replace(
  ".observe(root,",
  ".observe(root || document.documentElement,",
);
await mkdir(path.join(publicRoot, "workflow"), { recursive: true });
await writeFile(path.join(publicRoot, "workflow/index.html"), workflow);
console.log(
  "Prepared shared patient/terminal presentation assets and local spreadsheet parser.",
);
