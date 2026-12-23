// Builds the homepage hero slider's backdrops from real photographs: each
// photo is cropped to a consistent frame, placed on the right of a charcoal
// stage and faded into it on the left, where the live headline sits (see
// lib/features/home/hero_slider.dart). The images carry no text.
//
//   cd tool/render_scenes && node hero_slides.js [slide ...]
//
// Writes assets/images/hero_slides/<slide>.webp (wide, 1920x520) and
// <slide>_m.webp (photo over a fade, 1000x640, for phones and tablets).
// Every source is an Unsplash-licence photograph already in assets/images
// (see PHOTO_CREDITS.md). Set CHROME_PATH if Chrome is not at the default
// Windows location.
const http = require('http');
const fs = require('fs');
const path = require('path');
const puppeteer = require('puppeteer-core');

const root = path.resolve(__dirname, '../..');
const outDir = path.join(root, 'assets/images/hero_slides');
const chrome = process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe';

// [slide, source photo, object-position on the wide frame, on the tall frame]
const slides = [
  ['brand', 'business/hero.webp', '50% 35%', '50% 30%'],
  ['website', 'services/website_development.webp', '40% 8%', '40% 40%'],
  ['mobile', 'business/mobile_app_development.webp', '72% 30%', '75% 45%'],
  ['software', 'services/digital_marketing.webp', '60% 50%', '55% 50%'],
  ['ecommerce', 'services/ecommerce_development.webp', '65% 30%', '70% 45%'],
  ['ai', 'internship_careers/ai_automation.webp', '35% 12%', '40% 40%'],
];

const STAGE = '#141210';
const types = { '.html': 'text/html', '.jpg': 'image/jpeg', '.png': 'image/png', '.webp': 'image/webp' };

function serve() {
  const server = http.createServer((req, res) => {
    const file = path.join(root, 'assets/images', decodeURIComponent(req.url.split('?')[0]).replace(/^\/+/, ''));
    fs.readFile(file, (err, data) => {
      if (err) return res.writeHead(404).end();
      res.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream' }).end(data);
    });
  });
  return new Promise((resolve) => server.listen(0, () => resolve(server)));
}

function composeHtml(src, position, { w, h, tall }) {
  // Wide: the photo fills the right 58%, fading into the stage on its left
  // edge. Tall: the photo fills the frame, fading into the stage below.
  const panel = tall ? `left:0;top:0;width:${w}px;height:${h}px` : `left:${w * 0.42}px;top:0;width:${w * 0.58}px;height:${h}px`;
  const fade = tall
    ? `linear-gradient(180deg, rgba(20,18,16,.10) 0%, rgba(20,18,16,0) 40%, rgba(20,18,16,.70) 78%, ${STAGE} 100%)`
    : `linear-gradient(90deg, ${STAGE} 0%, rgba(20,18,16,.92) 12%, rgba(20,18,16,.58) 34%, rgba(20,18,16,.16) 68%, rgba(20,18,16,.20) 100%),
       linear-gradient(0deg, rgba(20,18,16,.55) 0%, rgba(20,18,16,0) 30%),
       linear-gradient(180deg, rgba(20,18,16,.30) 0%, rgba(20,18,16,0) 22%)`;
  return `<!doctype html><html><body style="margin:0;width:${w}px;height:${h}px;overflow:hidden;position:relative;background:${STAGE}">
<img src="${src}" style="position:absolute;${panel};object-fit:cover;object-position:${position};filter:saturate(.92) contrast(1.03)">
<!-- a touch of champagne warmth ties every photo to the palette -->
<div style="position:absolute;${panel};background:rgba(198,164,106,.10);mix-blend-mode:soft-light"></div>
<div style="position:absolute;${panel};background:${fade}"></div>
</body></html>`;
}

(async () => {
  fs.mkdirSync(outDir, { recursive: true });
  const server = await serve();
  const port = server.address().port;
  const browser = await puppeteer.launch({ executablePath: chrome, headless: 'new' });
  const page = await browser.newPage();
  const only = process.argv.slice(2);
  for (const [name, source, wide, tall] of slides) {
    if (only.length && !only.includes(name)) continue;
    for (const [suffix, w, h, isTall, position] of [['', 1920, 520, false, wide], ['_m', 1000, 640, true, tall]]) {
      await page.setViewport({ width: w, height: h, deviceScaleFactor: 1 });
      await page.setContent(composeHtml(`http://localhost:${port}/${source}`, position, { w, h, tall: isTall }), { waitUntil: 'load' });
      await new Promise((r) => setTimeout(r, 250));
      const target = path.join(outDir, `${name}${suffix}.webp`);
      await page.screenshot({ path: target, type: 'webp', quality: isTall ? 74 : 76, clip: { x: 0, y: 0, width: w, height: h } });
      console.log(`rendered ${path.relative(root, target)} (${Math.round(fs.statSync(target).size / 1024)} KB)`);
    }
  }
  await browser.close();
  server.close();
})();
