// Render original sample files into review pages without changing image pixels.
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('/Users/daoule/.npm/_npx/e41f203b7505f1fb/node_modules/playwright');
const base = __dirname;
const escape = s => String(s).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('"', '&quot;');
(async () => {
  const rows = JSON.parse(fs.readFileSync(path.join(base, 'sample_checks.json'), 'utf8')).filter(r => r.status === 'valid_image');
  const browser = await chromium.launch({ executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true });
  const page = await browser.newPage({ viewport: { width: 1200, height: 1150 }, deviceScaleFactor: 1 });
  const folder = path.join(base, 'review_sheets');
  fs.mkdirSync(folder, { recursive: true });
  const cropOnly = process.argv.includes('--crop-only');
  for (let start = 0; !cropOnly && start < rows.length; start += 12) {
    const html = `<!doctype html><meta charset="utf-8"><style>body{margin:12px;background:#eef3f4;font:14px sans-serif;color:#142831}main{display:grid;grid-template-columns:repeat(4,1fr);gap:10px}article{background:white;padding:10px}img{width:260px;height:240px;object-fit:contain}p{margin:6px 0;min-height:42px}</style><h1>원본 검수 ${start + 1}–${Math.min(start + 12, rows.length)}</h1><main>` + rows.slice(start, start + 12).map((r, i) => `<article><b>${start + i + 1}. ${escape(r.manufacturer)}</b><img src="../${escape(r.localFile)}"><p>${escape(r.productLabel)}</p></article>`).join('') + '</main>';
    const file = path.join(folder, `sheet-${start / 12}.html`);
    fs.writeFileSync(file, html);
    await page.goto('file://' + file);
    const result = await page.evaluate(async () => {
      await Promise.all([...document.images].map(im => im.decode().catch(() => {})));
      return [...document.images].every(im => im.naturalWidth > 0);
    });
    if (!result) throw new Error('local review image failed');
    await page.screenshot({ path: path.join(folder, `sheet-${start / 12}.png`), fullPage: true });
  }
  await page.goto('file://' + path.join(base, 'crop_preview.html'));
  await page.evaluate(() => Promise.all([...document.images].map(im => im.decode())));
  await page.screenshot({ path: path.join(base, 'crop_preview.png'), fullPage: true });
  await browser.close();
  console.log(cropOnly ? 'Existing original sheets retained; crop preview rendered.' : `Rendered ${rows.length} original images; crop preview rendered.`);
})();
