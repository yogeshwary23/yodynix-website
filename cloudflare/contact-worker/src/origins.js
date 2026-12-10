// Besides the exact origins in ALLOWED_ORIGINS, the site's own Cloudflare
// Pages URLs (production and per-deploy previews) and local development on
// any port may call the API. Anything else is refused.
const PAGES_ORIGIN = /^https:\/\/(?:[a-z0-9-]+\.)?yodynix-website\.pages\.dev$/;
const LOCAL_ORIGIN = /^http:\/\/(?:localhost|127\.0\.0\.1)(?::\d{1,5})?$/;

export function allowedOrigins(env) {
  const exact = new Set(
    String(env.ALLOWED_ORIGINS ?? '')
      .split(',')
      .map((o) => o.trim().replace(/\/$/, ''))
      .filter(Boolean),
  );
  return { has: (origin) => exact.has(origin) || PAGES_ORIGIN.test(origin) || LOCAL_ORIGIN.test(origin) };
}
