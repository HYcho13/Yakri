const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('/Users/daoule/.npm/_npx/e41f203b7505f1fb/node_modules/playwright');
(async () => {
  const browser = await chromium.launch({ executablePath: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless: true });
  const page = await browser.newPage();
  const requests = [], errors = [];
  page.on('request', r => { if (r.url().startsWith('https://www.ckdpharm.com/') && /productList/.test(r.url())) requests.push({ url: r.url(), method: r.method() }); });
  page.on('pageerror', e => errors.push(e.message));
  await page.goto('https://www.ckdpharm.com/product/productList.do?searchCategory=PROD_NAME&choYn=N&prodName=', { waitUntil: 'domcontentloaded', timeout: 30000 });
  await page.locator('li.num[data-page="2"] a').click();
  await page.waitForTimeout(1500);
  const result = { afterClickUrl: page.url(), requests, errors };
  fs.writeFileSync(path.join(__dirname, 'ckd_pagination_browser.json'), JSON.stringify(result, null, 2));
  console.log(JSON.stringify(result));
  await browser.close();
})();
