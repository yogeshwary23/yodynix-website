// Builds the enquiry notification: a multipart/alternative message with a
// branded HTML part and a plain-text part. All user content is HTML-escaped.

import { base64Lines, encodeHeaderWord } from './encoding.js';

export const SUBJECT = 'New Project Enquiry – YODYNIX';

const NOT_PROVIDED = 'Not provided';

export function escapeHtml(text) {
  return String(text)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

/** "14 November 2026, 8:11 pm IST" */
export function formatSubmittedAt(date) {
  const text = new Intl.DateTimeFormat('en-IN', {
    timeZone: 'Asia/Kolkata',
    day: 'numeric',
    month: 'long',
    year: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
    hour12: true,
  }).format(date);
  return `${text} IST`;
}

function rows(e, submittedAt) {
  return [
    ['Customer Name', e.fullName],
    ['WhatsApp / Mobile', e.mobile],
    ['Required Services', e.services.join(', ')],
    ['Submitted', submittedAt],
  ];
}

export function buildText(e, submittedAt) {
  const lines = ['New Project Enquiry – YODYNIX', '='.repeat(30), ''];
  for (const [label, value] of rows(e, submittedAt)) lines.push(`${label}: ${value}`);
  lines.push('', 'Description:', '-'.repeat(20), e.description, '', '—', 'Sent from the enquiry form on yodynix.it.com.', `Contact ${e.fullName} on WhatsApp / phone: ${e.mobile}`);
  return lines.join('\n');
}

export function buildHtml(e, submittedAt) {
  const tableRows = rows(e, submittedAt)
    .map(([label, value]) => {
      let cell = escapeHtml(value);
      if (label === 'WhatsApp / Mobile') cell = `<a href="tel:${escapeHtml(e.mobile.replace(/[^\d+]/g, ''))}" style="color:#86662F;text-decoration:none;">${cell}</a>`;
      const muted = value === NOT_PROVIDED ? 'color:#8a94ab;' : 'color:#2A2826;';
      return `<tr>
  <td style="padding:10px 0;border-bottom:1px solid #e6e1d8;width:38%;vertical-align:top;font-size:13px;color:#6E685E;">${escapeHtml(label)}</td>
  <td style="padding:10px 0 10px 12px;border-bottom:1px solid #e6e1d8;vertical-align:top;font-size:14px;font-weight:600;${muted}word-break:break-word;">${cell}</td>
</tr>`;
    })
    .join('\n');
  const whatsapp = e.mobile.replace(/\D/g, '');

  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light">
<title>${escapeHtml(SUBJECT)}</title>
</head>
<body style="margin:0;padding:0;background:#F2EEE6;font-family:Segoe UI,Roboto,Helvetica,Arial,sans-serif;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#F2EEE6;padding:24px 12px;">
<tr><td align="center">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:600px;background:#ffffff;border-radius:14px;overflow:hidden;border:1px solid #e6e1d8;">
  <tr><td style="background:#2A2826;padding:26px 28px 22px;">
    <div style="font-size:22px;font-weight:800;letter-spacing:3px;color:#ffffff;">YODYNIX</div>
    <div style="font-size:12px;color:#D9BF8C;margin-top:4px;letter-spacing:0.4px;">Digital Technology &amp; Innovation Studio</div>
  </td></tr>
  <tr><td style="height:4px;background:#C6A46A;font-size:0;line-height:0;">&nbsp;</td></tr>
  <tr><td style="padding:26px 28px 8px;">
    <div style="font-size:20px;font-weight:700;color:#2A2826;">New Project Enquiry</div>
    <div style="font-size:13px;color:#6E685E;margin-top:6px;">Submitted through the enquiry form on yodynix.it.com</div>
  </td></tr>
  <tr><td style="padding:8px 28px 4px;">
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
${tableRows}
    </table>
  </td></tr>
  <tr><td style="padding:18px 28px 6px;">
    <div style="font-size:13px;color:#6E685E;margin-bottom:8px;">Description</div>
    <div style="font-size:14px;line-height:1.6;color:#2A2826;background:#F9F7F3;border:1px solid #e6e1d8;border-left:3px solid #C6A46A;border-radius:8px;padding:14px 16px;word-break:break-word;">${escapeHtml(e.description).replace(/\n/g, '<br>')}</div>
  </td></tr>
  <tr><td style="padding:20px 28px 28px;">
    <a href="https://wa.me/${escapeHtml(whatsapp)}" style="display:inline-block;background:#C6A46A;color:#2A2826;font-size:14px;font-weight:600;text-decoration:none;padding:11px 20px;border-radius:8px;">Message ${escapeHtml(e.fullName)} on WhatsApp</a>
  </td></tr>
</table>
</td></tr>
</table>
</body>
</html>`;
}

/**
 * Full RFC 5322 message with CRLF line endings.
 * [e] must already be validated — its email and name contain no line breaks.
 */
export function buildMessage(e, { from, to, now = new Date(), messageIdDomain = 'yodynix.it.com' }) {
  const submittedAt = formatSubmittedAt(now);
  const boundary = `yodynix-${crypto.randomUUID()}`;
  const headers = [
    `From: ${encodeHeaderWord('YODYNIX Website')} <${from}>`,
    `To: <${to}>`,
    `Subject: ${encodeHeaderWord(SUBJECT)}`,
    `Date: ${now.toUTCString().replace('GMT', '+0000')}`,
    `Message-ID: <${crypto.randomUUID()}@${messageIdDomain}>`,
    'MIME-Version: 1.0',
    'X-Mailer: YODYNIX Contact Worker',
    `Content-Type: multipart/alternative; boundary="${boundary}"`,
  ];
  const body = [
    `--${boundary}`,
    'Content-Type: text/plain; charset=UTF-8',
    'Content-Transfer-Encoding: base64',
    '',
    base64Lines(buildText(e, submittedAt)),
    `--${boundary}`,
    'Content-Type: text/html; charset=UTF-8',
    'Content-Transfer-Encoding: base64',
    '',
    base64Lines(buildHtml(e, submittedAt)),
    `--${boundary}--`,
    '',
  ];
  return [...headers, '', ...body].join('\r\n');
}
