// Opens the page in Chrome at iPhone size, swipes twice and prints the page's own report.
const { chromium } = require('playwright-core');
(async () => {
  const browser = await chromium.launch({ channel: 'chrome' });
  const page = await browser.newPage({ viewport: { width: 393, height: 852 }, isMobile: true, hasTouch: true });
  await page.goto('http://localhost:8123/');
  for (let i = 0; i < 3; i++) {
    await page.waitForTimeout(8000);
    await page.evaluate(() => document.getElementById('feed').scrollBy({ top: document.getElementById('feed').clientHeight, behavior: 'smooth' }));
  }
  console.log(await page.evaluate(() => log.join('\n')));
  await browser.close();
})();
