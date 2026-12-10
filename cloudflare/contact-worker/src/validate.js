// Server-side validation for enquiry submissions. Mirrors the Flutter form's
// rules but never relies on them: every field is re-checked and cleaned here.

export const CONTACT_METHODS = ['Email', 'Phone Call', 'WhatsApp'];

/** The only services the Contact page offers; anything else is refused. */
export const SERVICES = [
  'Website Development',
  'Mobile Application Development',
  'Custom Software / ERP',
  'E-commerce Development',
  'AI Solutions & Chatbots',
  'Other',
];

/** Indian mobile: ten digits starting 6–9, optionally behind +91, 91 or 0. */
export function isIndianMobile(value) {
  if (!/^[\d+\-\s()]{10,20}$/.test(value)) return false;
  return /^(?:\+?91|0)?[6-9]\d{9}$/.test(value.replace(/[\s\-()]/g, ''));
}

export const EMAIL_PATTERN = /^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*\.[A-Za-z]{2,}$/;

/** Single-line text: no control characters at all (blocks header injection). */
export function cleanLine(value) {
  if (typeof value !== 'string') return '';
  return value
    .normalize('NFC')
    .replace(/[\p{Cc}\p{Zl}\p{Zp}]+/gu, ' ')
    .replace(/\s{2,}/g, ' ')
    .trim();
}

/** Multi-line text: keeps line breaks, drops every other control character. */
export function cleanBlock(value) {
  if (typeof value !== 'string') return '';
  return value
    .normalize('NFC')
    .replace(/\r\n?/g, '\n')
    .replace(/\t/g, ' ')
    .replace(/(?!\n)[\p{Cc}\p{Zl}\p{Zp}]/gu, '')
    .replace(/\n{3,}/g, '\n\n')
    .trim();
}

/**
 * The Contact page enquiry: services (one or more), name, a WhatsApp /
 * mobile number and a short description. Anything else in the body is ignored.
 * @returns {{ ok: true, data: object } | { ok: false, errors: Record<string, string> }}
 */
export function validateEnquiry(body) {
  if (body === null || typeof body !== 'object' || Array.isArray(body)) {
    return { ok: false, errors: { _: 'Expected a JSON object' } };
  }

  // `service` (a single string) is what the previous form sent; still read so it is checked like the rest.
  const raw = Array.isArray(body.services) ? body.services : typeof body.service === 'string' ? [body.service] : [];
  const services = [...new Set(raw.map(cleanLine).filter(Boolean))];
  const data = {
    fullName: cleanLine(body.fullName),
    description: cleanBlock(body.description),
    mobile: cleanLine(body.mobile),
    services,
    service: services.join(', '),
  };
  const errors = {};

  if (data.fullName.length < 2 || data.fullName.length > 100) errors.fullName = 'Full name must be 2–100 characters';
  if (data.description.length < 10 || data.description.length > 1500) {
    errors.description = 'Description must be 10–1500 characters';
  }

  if (!isIndianMobile(data.mobile)) errors.mobile = 'A valid Indian mobile number is required';

  if (services.length === 0) errors.services = 'Choose at least one service';
  else if (services.some((x) => !SERVICES.includes(x))) errors.services = 'Choose services from the list';

  return Object.keys(errors).length ? { ok: false, errors } : { ok: true, data };
}
