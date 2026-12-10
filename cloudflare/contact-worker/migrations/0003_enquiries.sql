-- Quick service enquiries from the Contact page (services + name, company,
-- WhatsApp number). Saved before the HR email is sent; failed emails are
-- retried by the cron, like careers applications.
CREATE TABLE IF NOT EXISTS enquiries (
  id TEXT PRIMARY KEY,
  -- One per form submission, sent by the site, so a retried request is
  -- recognised instead of stored twice.
  submission_id TEXT NOT NULL UNIQUE,
  full_name TEXT NOT NULL,
  company TEXT NOT NULL DEFAULT '',
  mobile TEXT NOT NULL,
  services TEXT NOT NULL,
  created_at TEXT NOT NULL,
  notify_status TEXT NOT NULL DEFAULT 'pending' CHECK (notify_status IN ('pending', 'sent', 'failed')),
  notify_attempts INTEGER NOT NULL DEFAULT 0,
  notify_error TEXT,
  notified_at TEXT
);

CREATE INDEX IF NOT EXISTS enquiries_by_visitor ON enquiries (mobile, created_at);
CREATE INDEX IF NOT EXISTS enquiries_by_notify ON enquiries (notify_status, created_at);
