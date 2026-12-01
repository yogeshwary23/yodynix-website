// Cold-load timing for the YODYNIX web build in headless Chrome.
//
//   node measure.js <url> [runs] [profile]
//
// <url> is a running server, e.g. one started by `node serve.js`, or the
// debug server from `flutter run -d web-server`. Each run uses a fresh
// browser profile (empty cache), at desktop size 1440 x 900, on a
// throttled network. Profiles: broadband (25 Mbps down, 5 up, 30 ms; the
// default), fast4g (9 Mbps, 1.5 up, 85 ms) or none.
//
// Reports, as medians over the runs:
//   splash   first contentful paint (the HTML splash)
//   frame    Flutter's first frame (`flutter-first-frame`): the first
//            screen with real content
//   hero     the first meaningful screen: the later of the first frame and
//            the arrival of the hero's brand fonts (Sora, Inter) and photo
//   loaded   the last network response of the initial load (measured once
//            the network has been quiet for 500 ms)
// plus main-thread long tasks before the first frame and the slowest assets.
// (needs ../render_scenes/node_modules)
const path = require('path');
const puppeteer = require(path.join(__dirname, '../render_scenes/node_modules/puppeteer-core'));

const chrome = process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const url = process.argv[2] || 'http://localhost:8090/';
const runs = Number(process.argv[3] || 3);
const profiles = {
  broadband: { download: (25e6 / 8), upload: (5e6 / 8), latency: 30 },
  fast4g: { download: (9e6 / 8), upload: (1.5e6 / 8), latency: 85 },
  none: null,
};
const network = profiles[process.argv[4] || 'broadband'];

async function once() {
  const browser = await puppeteer.launch({
    executablePath: chrome,
    args: ['--enable-unsafe-swiftshader', '--use-angle=swiftshader', '--window-size=1440,900'],
    protocolTimeout: 600000,
  });
  try {
    const page = await browser.newPage();
    await page.setViewport({ width: 1440, height: 900 });
    const cdp = await page.createCDPSession();
    await cdp.send('Network.enable');
    // Every run is a new browser profile, so the HTTP cache starts empty. (Disabling
    // the cache instead would also make Chrome ignore <link rel=preload> responses.)
    if (network) {
      await cdp.send('Network.emulateNetworkConditions', {
        offline: false,
        latency: network.latency,
        downloadThroughput: network.download,
        uploadThroughput: network.upload,
      });
    }

    const requests = new Map();
    let pending = 0;
    let lastResponse = 0;
    cdp.on('Network.requestWillBeSent', (e) => {
      if (!requests.has(e.requestId)) pending++;
      requests.set(e.requestId, { url: e.request.url, start: e.timestamp, bytes: 0 });
    });
    const finish = (e, failed) => {
      const r = requests.get(e.requestId);
      if (!r || r.end) return;
      pending--;
      r.end = e.timestamp;
      r.failed = failed;
      if (!failed) r.bytes = e.encodedDataLength;
      lastResponse = Date.now();
    };
    cdp.on('Network.loadingFinished', (e) => finish(e, false));
    cdp.on('Network.loadingFailed', (e) => finish(e, true));
    const errors = [];
    page.on('console', (m) => {
      if (m.type() === 'error' || m.type() === 'warning') errors.push(`${m.type()}: ${m.text().slice(0, 200)}`);
    });
    page.on('pageerror', (e) => errors.push(`pageerror: ${String(e).slice(0, 200)}`));

    await page.evaluateOnNewDocument(() => {
      window.__perf = { longTasks: [] };
      window.addEventListener('flutter-first-frame', () => { window.__perf.frame = performance.now(); });
      new PerformanceObserver((list) => {
        for (const e of list.getEntries()) window.__perf.longTasks.push([e.startTime, e.duration]);
      }).observe({ type: 'longtask', buffered: true });
    });

    const navStart = Date.now();
    await page.goto(url, { waitUntil: 'domcontentloaded', timeout: 300000 });
    await page.waitForFunction(() => window.__perf.frame !== undefined, { timeout: 300000, polling: 50 });
    // Settle: no response for 500 ms and nothing in flight (or 60 s cap).
    while (Date.now() - navStart < 300000) {
      await new Promise((r) => setTimeout(r, 100));
      if (pending <= 0 && Date.now() - lastResponse > 500) break;
    }
    const perf = await page.evaluate(() => ({
      ...window.__perf,
      fcp: performance.getEntriesByName('first-contentful-paint')[0]?.startTime,
      origin: performance.timeOrigin,
    }));
    const t0 = Math.min(...[...requests.values()].map((r) => r.start));
    const all = [...requests.values()].filter((r) => r.end);
    const loaded = Math.max(...all.map((r) => r.end)) - t0;
    const heroAssets = all.filter((r) => /fonts\/(Sora|Inter)|images\/(hero|renders\/hero)\./.test(r.url));
    const hero = Math.max(perf.frame, ...heroAssets.map((r) => (r.end - t0) * 1000));
    const beforeFrame = perf.longTasks.filter(([s]) => s < perf.frame);
    return {
      splash: perf.fcp,
      frame: perf.frame,
      hero,
      loaded: loaded * 1000,
      requests: all.length,
      bytes: all.reduce((a, r) => a + r.bytes, 0),
      longTaskMs: beforeFrame.reduce((a, [, d]) => a + d, 0),
      longestTaskMs: Math.max(0, ...beforeFrame.map(([, d]) => d)),
      slowest: all
        .map((r) => ({ url: r.url.replace(/^https?:\/\/[^/]+/, ''), ms: (r.end - r.start) * 1000, endMs: (r.end - t0) * 1000, kb: r.bytes / 1024, failed: r.failed }))
        .sort((a, b) => b.ms - a.ms)
        .slice(0, 8),
      timeline: all
        .map((r) => ({ url: r.url.replace(/^https?:\/\/[^/]+/, ''), startMs: (r.start - t0) * 1000, endMs: (r.end - t0) * 1000, kb: r.bytes / 1024 }))
        .sort((a, b) => a.endMs - b.endMs),
      failed: all.filter((r) => r.failed).map((r) => r.url),
      errors: errors.slice(0, 10),
    };
  } finally {
    await browser.close();
  }
}

const median = (xs) => [...xs].sort((a, b) => a - b)[Math.floor(xs.length / 2)];
const fmt = (ms) => `${(ms / 1000).toFixed(2)} s`;

(async () => {
  const results = [];
  for (let i = 0; i < runs; i++) {
    const r = await once();
    results.push(r);
    if (r.frame > 8000) {
      console.log(`  SLOW RUN ${i + 1}: timeline`);
      for (const t of r.timeline) console.log(`    ${fmt(t.startMs).padStart(8)} -> ${fmt(t.endMs).padStart(8)}  ${t.kb.toFixed(0).padStart(6)} KB  ${t.url.slice(0, 90)}`);
      if (r.errors.length) console.log('  console:', r.errors);
    }
    console.log(`run ${i + 1}: splash ${fmt(r.splash)}  first frame ${fmt(r.frame)}  hero ${fmt(r.hero)}  loaded ${fmt(r.loaded)}  ${r.requests} requests  ${(r.bytes / 1048576).toFixed(1)} MB`);
  }
  const m = (k) => median(results.map((r) => r[k]));
  console.log(`\nMEDIAN of ${runs} (${process.argv[4] || 'broadband'}):`);
  console.log(`  first visible content (splash FCP): ${fmt(m('splash'))}`);
  console.log(`  first Flutter frame:                ${fmt(m('frame'))}`);
  console.log(`  first meaningful screen (hero):     ${fmt(m('hero'))}`);
  console.log(`  initial load complete:              ${fmt(m('loaded'))}`);
  console.log(`  requests / transferred:             ${m('requests')} / ${(m('bytes') / 1048576).toFixed(1)} MB`);
  console.log(`  long tasks before first frame:      ${Math.round(m('longTaskMs'))} ms total, longest ${Math.round(m('longestTaskMs'))} ms`);
  const last = results[results.length - 1];
  console.log('  slowest requests (last run):');
  for (const s of last.slowest) console.log(`    ${fmt(s.ms).padStart(8)}  done@${fmt(s.endMs).padStart(8)}  ${s.kb.toFixed(0).padStart(6)} KB  ${s.url}${s.failed ? '  FAILED' : ''}`);
  if (process.env.TIMELINE) {
    console.log(`  timeline (last run; first frame at ${fmt(last.frame)}):`);
    for (const t of last.timeline) console.log(`    ${fmt(t.startMs).padStart(8)} -> ${fmt(t.endMs).padStart(8)}  ${t.kb.toFixed(0).padStart(6)} KB  ${t.url.slice(0, 90)}`);
  }
  if (last.failed.length) console.log('  failed:', last.failed);
  if (last.errors.length) console.log('  console:', last.errors);
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
