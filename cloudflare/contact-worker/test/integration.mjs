// End-to-end checks against a running Worker (default: wrangler dev on :8787)
// with test/fake-smtp.mjs as the SMTP server.
//   node test/integration.mjs <fakeSmtpOutDir>
import assert from 'node:assert/strict';
import { readdirSync, readFileSync, rmSync } from 'node:fs';
import { join } from 'node:path';

const BASE = process.env.WORKER_URL ?? 'http://127.0.0.1:8787';
const ORIGIN = 'http://localhost:8080';
const outDir = process.argv[2];
const valid = {
  fullName: 'Asha Patil',
  mobile: '+91 98765 43210',
  services: ['Website Development', 'AI Solutions & Chatbots'],
  description: 'We need a five-page website for our shop.\n.\nWith an enquiry form & a gallery <script>alert(1)</script>',
  submissionId: 'integration-test-0000000000000001',
  website: '',
  elapsedMs: 45000,
};
const post = (body, { origin = ORIGIN, type = 'application/json', raw } = {}) =>
  fetch(`${BASE}/api/contact`, {
    method: 'POST',
    headers: { ...(origin ? { Origin: origin } : {}), 'Content-Type': type },
    body: raw ?? JSON.stringify(body),
  });
const messages = () => readdirSync(outDir).filter((f) => f.endsWith('.json'));

let n = 0;
async function check(name, fn) {
  await fn();
  console.log(`ok ${++n} - ${name}`);
}

rmSync(outDir, { recursive: true, force: true });
await import('node:fs').then((fs) => fs.mkdirSync(outDir, { recursive: true }));

await check('health endpoint', async () => {
  const r = await fetch(`${BASE}/api/health`);
  assert.equal(r.status, 200);
  assert.deepEqual(await r.json(), { ok: true, service: 'yodynix-contact', configured: true });
});
await check('preflight from allowed origin', async () => {
  const r = await fetch(`${BASE}/api/contact`, { method: 'OPTIONS', headers: { Origin: ORIGIN, 'Access-Control-Request-Method': 'POST' } });
  assert.equal(r.status, 204);
  assert.equal(r.headers.get('access-control-allow-origin'), ORIGIN);
});
await check('preflight from other origin is refused', async () => {
  const r = await fetch(`${BASE}/api/contact`, { method: 'OPTIONS', headers: { Origin: 'https://evil.example' } });
  assert.equal(r.status, 403);
  assert.equal(r.headers.get('access-control-allow-origin'), null);
});
await check('POST from other origin / no origin is refused', async () => {
  assert.equal((await post(valid, { origin: 'https://evil.example' })).status, 403);
  assert.equal((await post(valid, { origin: null })).status, 403);
});
await check('non-JSON body is refused', async () => {
  assert.equal((await post(null, { type: 'text/plain', raw: 'hi' })).status, 415);
});
await check('oversized body is refused', async () => {
  assert.equal((await post({ ...valid, description: 'x'.repeat(20000) })).status, 413);
});
await check('GET on /api/contact is refused', async () => {
  assert.equal((await fetch(`${BASE}/api/contact`, { headers: { Origin: ORIGIN } })).status, 405);
});

await check('valid enquiry is saved, then delivered to HR via SMTP', async () => {
  const r = await post(valid);
  assert.equal(r.status, 200, await r.clone().text());
  const body = await r.json();
  assert.equal(body.ok, true);
  assert.equal(body.notified, true);
  assert.ok(body.id);
  assert.equal(r.headers.get('access-control-allow-origin'), ORIGIN);
  const files = messages();
  assert.equal(files.length, 1);
  const m = JSON.parse(readFileSync(join(outDir, files[0]), 'utf8'));
  assert.equal(m.authed, true);
  assert.equal(m.user, 'hr@yodynix.it.com');
  assert.equal(m.from, '<hr@yodynix.it.com>');
  assert.deepEqual(m.to, ['<hr@yodynix.it.com>']);
  const [head, ...rest] = m.data.split('\r\n\r\n');
  assert.ok(!/^Reply-To:/m.test(head), 'no applicant address, so no Reply-To');
  assert.match(head, /^From: YODYNIX Website <hr@yodynix\.it\.com>$/m);
  const parts = rest.join('\r\n\r\n').split(/--yodynix-[0-9a-f-]+/);
  const decode = (p) => Buffer.from(p.split('\r\n\r\n')[1].replace(/\s/g, ''), 'base64').toString('utf8');
  const text = decode(parts[1]);
  const html = decode(parts[2]);
  assert.match(text, /Customer Name: Asha Patil/);
  assert.match(text, /WhatsApp \/ Mobile: \+91 98765 43210/);
  assert.match(text, /Required Services: Website Development, AI Solutions & Chatbots/);
  assert.ok(text.includes('\n.\n'), 'dot line survives dot-stuffing');
  assert.ok(html.includes('&lt;script&gt;alert(1)&lt;/script&gt;'));
  assert.ok(!html.includes('<script>'));
  for (const label of ['Customer Name', 'WhatsApp / Mobile', 'Required Services', 'Submitted', 'Description']) assert.ok(html.includes(label), label);
  for (const gone of ['Email', 'Company', 'Budget', 'Timeline']) assert.ok(!html.includes(gone), `no ${gone} row`);
});
await check('the same submission sent again is not stored or emailed twice', async () => {
  const r = await post(valid);
  assert.equal(r.status, 200);
  assert.equal((await r.json()).notified, undefined);
  assert.equal(messages().length, 1);
});
await check('invalid enquiry (bad mobile, removed service, no description) is rejected and not sent', async () => {
  const r = await post({ ...valid, submissionId: 'integration-test-0000000000000002', mobile: '12345', services: ['Digital Marketing'], description: '' });
  assert.equal(r.status, 400);
  const body = await r.json();
  assert.deepEqual(Object.keys(body.fields).sort(), ['description', 'mobile', 'services']);
  assert.equal(messages().length, 1);
});
await check('honeypot submission gets a quiet 200 and is not sent', async () => {
  const r = await post({ ...valid, website: 'http://spam.example' });
  assert.equal(r.status, 200);
  assert.equal(messages().length, 1);
});
await check('instant submission is rejected and not sent', async () => {
  assert.equal((await post({ ...valid, elapsedMs: 300 })).status, 400);
  assert.equal(messages().length, 1);
});
await check('pages.dev and localhost origins may call the API; lookalikes may not', async () => {
  for (const o of ['https://yodynix-website.pages.dev', 'http://localhost:53421']) {
    const r = await fetch(`${BASE}/api/contact`, { method: 'OPTIONS', headers: { Origin: o } });
    assert.equal(r.status, 204, o);
    assert.equal(r.headers.get('access-control-allow-origin'), o);
  }
  const bad = await fetch(`${BASE}/api/contact`, { method: 'OPTIONS', headers: { Origin: 'https://yodynix-website.pages.dev.evil.com' } });
  assert.equal(bad.status, 403);
});
await check('rate limit: the 6th request within a minute gets 429', async () => {
  // Five requests have reached the limiter by now (valid, repeat, invalid, honeypot, too fast).
  const r = await post({ ...valid, mobile: '1' });
  assert.equal(r.status, 429);
  assert.equal(r.headers.get('retry-after'), '60');
});

// Careers is a separate endpoint and must be unaffected: a real multipart
// résumé upload is saved and emailed to HR with the file attached.
console.log('# waiting 62s for the rate limit window to reset before the Careers check');
await new Promise((resolve) => setTimeout(resolve, 62000));
await check('careers application with a résumé is saved and emailed to HR with the attachment', async () => {
  const form = new FormData();
  for (const [k, v] of Object.entries({
    kind: 'internship',
    position: 'UI/UX Design Intern',
    fullName: 'Integration Test Applicant',
    email: 'integration.test@example.com',
    mobile: '+91 98765 43210',
    education: 'B.Des. 2026',
    skills: 'Figma, prototyping',
    message: 'Integration test.',
    submissionId: 'integration-careers-000000000001',
    website: '',
    elapsedMs: '45000',
  })) form.set(k, v);
  const pdf = new Uint8Array([...Buffer.from('%PDF-1.4\n% integration test resume\n%%EOF\n')]);
  form.set('resume', new Blob([pdf], { type: 'application/pdf' }), 'integration-test-cv.pdf');
  const before = messages().length;
  const r = await fetch(`${BASE}/api/careers`, { method: 'POST', headers: { Origin: ORIGIN }, body: form });
  assert.equal(r.status, 200, await r.clone().text());
  const body = await r.json();
  assert.equal(body.ok, true);
  assert.equal(body.notified, true);
  const files = messages();
  assert.equal(files.length, before + 1);
  const newest = files.map((f) => join(outDir, f)).map((f) => ({ f, m: JSON.parse(readFileSync(f, 'utf8')) })).find((x) => /Content-Disposition: attachment; filename="[^"]+\.pdf"/.test(x.m.data));
  assert.ok(newest, 'the résumé PDF is attached to the HR email');
  assert.match(newest.m.data, /^Content-Type: multipart\/mixed;/m);
  assert.deepEqual(newest.m.to, ['<hr@yodynix.it.com>']);
});
console.log(`# ${n} checks passed`);
