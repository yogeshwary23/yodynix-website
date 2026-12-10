import assert from 'node:assert/strict';
import { test } from 'node:test';

import { buildHtml, buildMessage, escapeHtml, SUBJECT } from '../src/email.js';
import { allowedOrigins } from '../src/origins.js';
import { isIndianMobile, SERVICES, validateEnquiry } from '../src/validate.js';

const valid = {
  fullName: 'Asha Patil',
  mobile: '+91 98765 43210',
  services: ['Website Development', 'AI Solutions & Chatbots'],
  description: 'We need a five-page website for our shop.',
};

test('accepts a complete enquiry without an email address', () => {
  const r = validateEnquiry(valid);
  assert.equal(r.ok, true);
  assert.equal(r.data.service, 'Website Development, AI Solutions & Chatbots');
  assert.equal('email' in r.data, false);
});

test('description is required', () => {
  for (const description of [undefined, '', '   ', 'short']) {
    const r = validateEnquiry({ ...valid, description });
    assert.equal(r.ok, false);
    assert.deepEqual(Object.keys(r.errors), ['description']);
  }
  assert.equal(validateEnquiry({ ...valid, description: 'x'.repeat(1501) }).ok, false);
});

test('description keeps line breaks but strips other control characters', () => {
  const r = validateEnquiry({ ...valid, description: 'Line one is long\r\nLine two\u0000\u0007 here' });
  assert.equal(r.data.description, 'Line one is long\nLine two here');
});

test('removed fields (company, email, budget, …) are ignored, not required', () => {
  const r = validateEnquiry({ ...valid, email: 'not-an-email', businessName: 'Acme', budget: 'y', timeline: 'z' });
  assert.equal(r.ok, true);
  assert.deepEqual(Object.keys(r.data).sort(), ['description', 'fullName', 'mobile', 'service', 'services']);
});

test('rejects missing and malformed required fields', () => {
  const r = validateEnquiry({ fullName: 'A', mobile: '12', services: [], description: '' });
  assert.equal(r.ok, false);
  assert.deepEqual(Object.keys(r.errors).sort(), ['description', 'fullName', 'mobile', 'services']);
});

test('the previous single `service` string is still read, and checked against the list', () => {
  assert.equal(validateEnquiry({ ...valid, services: undefined, service: 'Website Development' }).data.services[0], 'Website Development');
  assert.equal(validateEnquiry({ ...valid, services: undefined, service: 'Digital Marketing' }).ok, false);
});

test('only the six offered services are accepted', () => {
  for (const s of SERVICES) assert.equal(validateEnquiry({ ...valid, services: [s] }).ok, true, s);
  for (const gone of ['Digital Marketing', 'UI/UX Design', 'Branding & Digital Presence', 'Business Automation', 'Made up']) {
    const r = validateEnquiry({ ...valid, services: ['Website Development', gone] });
    assert.equal(r.ok, false, gone);
    assert.deepEqual(Object.keys(r.errors), ['services']);
  }
});

test('Indian mobile numbers', () => {
  for (const ok of ['9876543210', '+91 98765 43210', '91-9876543210', '098765 43210', '(+91) 6000000000']) {
    assert.equal(isIndianMobile(ok), true, ok);
    assert.equal(validateEnquiry({ ...valid, mobile: ok }).ok, true, ok);
  }
  for (const bad of ['5876543210', '987654321', '98765432101', '+1 415 555 2671', '1234567', 'abcdefghij', '+91 12345 67890']) {
    assert.equal(isIndianMobile(bad), false, bad);
    assert.equal(validateEnquiry({ ...valid, mobile: bad }).ok, false, bad);
  }
});

test('rejects non-object bodies', () => {
  for (const body of [null, [], 'x', 42]) assert.equal(validateEnquiry(body).ok, false);
});

test('line breaks in names are neutralised', () => {
  const r = validateEnquiry({ ...valid, fullName: 'Asha\r\nBcc: x@evil.com' });
  assert.equal(r.ok, true);
  assert.ok(!/[\r\n]/.test(r.data.fullName));
});

test('escapes HTML in user content', () => {
  assert.equal(escapeHtml('<script>"x"&\'y\''), '&lt;script&gt;&quot;x&quot;&amp;&#39;y&#39;');
  const html = buildHtml({ ...validateEnquiry(valid).data, description: '<img src=x onerror=alert(1)>\nNext line' }, 'now');
  assert.ok(!html.includes('<img src=x'));
  assert.ok(html.includes('&lt;img src=x onerror=alert(1)&gt;<br>Next line'));
});

test('builds a multipart message with no Reply-To and every detail in both parts', () => {
  const data = validateEnquiry(valid).data;
  const msg = buildMessage(data, { from: 'hr@yodynix.it.com', to: 'hr@yodynix.it.com' });
  const [head] = msg.split('\r\n\r\n');
  assert.match(head, /^From: YODYNIX Website <hr@yodynix\.it\.com>$/m);
  assert.match(head, /^To: <hr@yodynix\.it\.com>$/m);
  assert.ok(!/^Reply-To:/m.test(head));
  const subject = head.match(/^Subject: =\?UTF-8\?B\?(.+)\?=$/m)[1];
  assert.equal(Buffer.from(subject, 'base64').toString('utf8'), SUBJECT);
  assert.ok(msg.split('\r\n').every((l) => l.length <= 998), 'no over-long lines');
  const decode = (type) => {
    const part = msg.split(`Content-Type: text/${type}`)[1];
    const b64 = part.split('\r\n\r\n')[1].split('\r\n--')[0];
    return Buffer.from(b64.replace(/\r\n/g, ''), 'base64').toString('utf8');
  };
  for (const body of [decode('plain'), decode('html')]) {
    for (const needle of ['Asha Patil', '+91 98765 43210', 'Website Development, AI Solutions &', 'five-page website for our shop']) {
      assert.ok(body.includes(needle), `missing ${needle}`);
    }
    assert.ok(!body.includes('Company'), 'no company row');
  }
});

test('CORS: site, Pages and local origins are allowed; others are not', () => {
  const allowed = allowedOrigins({ ALLOWED_ORIGINS: 'https://yodynix.it.com,https://www.yodynix.it.com/' });
  for (const ok of [
    'https://yodynix.it.com',
    'https://www.yodynix.it.com',
    'https://yodynix-website.pages.dev',
    'https://3f2a1b9c.yodynix-website.pages.dev',
    'http://localhost:8080',
    'http://localhost:53421',
    'http://127.0.0.1:5000',
  ]) assert.equal(allowed.has(ok), true, ok);
  for (const bad of [
    'https://evil.example.com',
    'https://yodynix-website.pages.dev.evil.com',
    'https://evilyodynix-website.pages.dev',
    'http://yodynix.it.com',
    'https://localhost:8080',
    'http://localhost.evil.com',
  ]) assert.equal(allowed.has(bad), false, bad);
});
