// Opens the page in Chrome at iPhone size, swipes twice and prints the page's own report.
const { chromium } = require('playwright-core');
(async () => {
  const browser = await chromium.launch({ channel: 'chrome' });
  const page = await browser.newPage({ viewport: { width: 393, height: 852 }, isMobile: true, hasTouch: true });
  const reply = await page.goto(process.argv[2]);
  console.log('page', reply.status(), await page.title(), await page.evaluate(() => document.querySelector('script[src*="app.js"]').src + ' topics=' + document.querySelectorAll('#topics input').length));
  for (let i = 0; i < 2; i++) {
    await page.waitForTimeout(6000);
    for (const frame of page.frames().slice(1)) console.log('player says:', (await frame.evaluate(() => document.body.innerText).catch(() => '')).replace(/\s+/g, ' ').slice(0, 200));
    await page.evaluate(() => document.getElementById('feed').scrollBy({ top: document.getElementById('feed').clientHeight, behavior: 'smooth' }));
  }
  console.log(await page.evaluate(() => log.join('\n')));
  await browser.close();
})();
