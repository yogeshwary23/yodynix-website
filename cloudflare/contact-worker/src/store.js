// Storage for careers applications: the record in D1 (APPLICATIONS_DB) and
// the résumé file in KV (RESUMES). Both are private to this Worker.

/** A second application for the same position from the same email within
 * this window is refused. */
export const DUPLICATE_WINDOW_MS = 24 * 60 * 60 * 1000;

/** The HR email is retried until it is sent or this many attempts fail. */
export const MAX_NOTIFY_ATTEMPTS = 6;

const SUBMISSION_ID = /^[A-Za-z0-9-]{8,64}$/;

export function storageConfigured(env) {
  return Boolean(env.APPLICATIONS_DB && env.RESUMES);
}

/** The site's per-submission key, or a fresh one if it sent none. */
export function submissionIdFrom(value) {
  const v = String(value ?? '').trim();
  return SUBMISSION_ID.test(v) ? v : crypto.randomUUID();
}

/**
 * Saves a validated application and its résumé.
 *
 * @returns {Promise<{ status: 'created' | 'resubmitted', id: string } | { status: 'duplicate' }>}
 *   `resubmitted`: this exact submission was already saved (a retried
 *   request); `duplicate`: the applicant already applied for this position
 *   recently. Throws if storage fails.
 */
export async function saveApplication(env, a, file, submissionId, now = new Date()) {
  const db = env.APPLICATIONS_DB;
  const previous = await db.prepare('SELECT id FROM applications WHERE submission_id = ?').bind(submissionId).first();
  if (previous) return { status: 'resubmitted', id: previous.id };

  const since = new Date(now.getTime() - DUPLICATE_WINDOW_MS).toISOString();
  const recent = await db
    .prepare('SELECT id FROM applications WHERE lower(email) = lower(?) AND position = ? AND created_at > ? LIMIT 1')
    .bind(a.email, a.position, since)
    .first();
  if (recent) return { status: 'duplicate' };

  const id = crypto.randomUUID();
  const resumeKey = `resume/${id}`;
  await env.RESUMES.put(resumeKey, file.bytes, {
    metadata: { filename: file.filename, mime: file.mime, applicationId: id },
  });
  try {
    await db
      .prepare(
        `INSERT INTO applications (id, submission_id, kind, position, full_name, email, mobile, education, skills,
           message, resume_key, resume_name, resume_mime, resume_size, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      )
      .bind(
        id,
        submissionId,
        a.kind,
        a.position,
        a.fullName,
        a.email,
        a.mobile,
        a.education,
        a.skills,
        a.message,
        resumeKey,
        file.filename,
        file.mime,
        file.bytes.byteLength,
        now.toISOString(),
      )
      .run();
  } catch (err) {
    // Never leave an orphaned file behind.
    await env.RESUMES.delete(resumeKey).catch(() => {});
    // Two copies of the same request raced: the other one was saved.
    const raced = await db.prepare('SELECT id FROM applications WHERE submission_id = ?').bind(submissionId).first();
    if (raced) return { status: 'resubmitted', id: raced.id };
    throw err;
  }
  return { status: 'created', id };
}

/** Records the outcome of one HR email attempt. */
export async function recordNotification(env, id, error, now = new Date()) {
  const db = env.APPLICATIONS_DB;
  if (error) {
    await db
      .prepare("UPDATE applications SET notify_status = 'failed', notify_attempts = notify_attempts + 1, notify_error = ? WHERE id = ?")
      .bind(String(error).slice(0, 500), id)
      .run();
  } else {
    await db
      .prepare("UPDATE applications SET notify_status = 'sent', notify_attempts = notify_attempts + 1, notify_error = NULL, notified_at = ? WHERE id = ?")
      .bind(now.toISOString(), id)
      .run();
  }
}

/** Applications whose HR email still needs sending, oldest first. Skips
 * very recent ones, which the request that saved them is still handling. */
export async function pendingNotifications(env, limit = 5, now = new Date()) {
  const before = new Date(now.getTime() - 2 * 60 * 1000).toISOString();
  const { results } = await env.APPLICATIONS_DB.prepare(
    `SELECT * FROM applications
     WHERE notify_status != 'sent' AND notify_attempts < ? AND created_at < ?
     ORDER BY created_at LIMIT ?`,
  )
    .bind(MAX_NOTIFY_ATTEMPTS, before, limit)
    .all();
  return results ?? [];
}

/** Rebuilds the validated application and résumé from a stored row. */
export async function loadApplication(env, row) {
  const bytes = await env.RESUMES.get(row.resume_key, 'arrayBuffer');
  if (!bytes) throw new Error(`résumé missing for ${row.id}`);
  return {
    application: {
      kind: row.kind,
      position: row.position,
      fullName: row.full_name,
      email: row.email,
      mobile: row.mobile,
      education: row.education,
      skills: row.skills,
      message: row.message,
    },
    file: { filename: row.resume_name, mime: row.resume_mime, bytes: new Uint8Array(bytes) },
  };
}

// ── Contact page enquiries (table `enquiries`) ─────────────────────────────

/** The same visitor (mobile + services) re-submitting within this window is
 * treated as a repeat of the first, not a new enquiry. */
export const ENQUIRY_DUPLICATE_WINDOW_MS = 10 * 60 * 1000;

export function enquiryStorageConfigured(env) {
  return Boolean(env.APPLICATIONS_DB);
}

/**
 * Saves a validated enquiry.
 * @returns {Promise<{ status: 'created' | 'resubmitted', id: string }>}
 *   `resubmitted`: this submission (or an identical one just now) is already
 *   saved and its email handled, so nothing new is sent. Throws on failure.
 */
export async function saveEnquiry(env, e, submissionId, now = new Date()) {
  const db = env.APPLICATIONS_DB;
  const previous = await db.prepare('SELECT id FROM enquiries WHERE submission_id = ?').bind(submissionId).first();
  if (previous) return { status: 'resubmitted', id: previous.id };

  const since = new Date(now.getTime() - ENQUIRY_DUPLICATE_WINDOW_MS).toISOString();
  const services = e.services.join(', ');
  const recent = await db
    .prepare('SELECT id FROM enquiries WHERE mobile = ? AND services = ? AND created_at > ? LIMIT 1')
    .bind(e.mobile, services, since)
    .first();
  if (recent) return { status: 'resubmitted', id: recent.id };

  const id = crypto.randomUUID();
  try {
    await db
      .prepare('INSERT INTO enquiries (id, submission_id, full_name, mobile, services, description, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)')
      .bind(id, submissionId, e.fullName, e.mobile, services, e.description, now.toISOString())
      .run();
  } catch (err) {
    const raced = await db.prepare('SELECT id FROM enquiries WHERE submission_id = ?').bind(submissionId).first();
    if (raced) return { status: 'resubmitted', id: raced.id };
    throw err;
  }
  return { status: 'created', id };
}

/** Records the outcome of one HR email attempt for an enquiry. */
export async function recordEnquiryNotification(env, id, error, now = new Date()) {
  const db = env.APPLICATIONS_DB;
  if (error) {
    await db
      .prepare("UPDATE enquiries SET notify_status = 'failed', notify_attempts = notify_attempts + 1, notify_error = ? WHERE id = ?")
      .bind(String(error).slice(0, 500), id)
      .run();
  } else {
    await db
      .prepare("UPDATE enquiries SET notify_status = 'sent', notify_attempts = notify_attempts + 1, notify_error = NULL, notified_at = ? WHERE id = ?")
      .bind(now.toISOString(), id)
      .run();
  }
}

/** Enquiries whose HR email still needs sending, oldest first. */
export async function pendingEnquiryNotifications(env, limit = 5, now = new Date()) {
  const before = new Date(now.getTime() - 2 * 60 * 1000).toISOString();
  const { results } = await env.APPLICATIONS_DB.prepare(
    `SELECT * FROM enquiries
     WHERE notify_status != 'sent' AND notify_attempts < ? AND created_at < ?
     ORDER BY created_at LIMIT ?`,
  )
    .bind(MAX_NOTIFY_ATTEMPTS, before, limit)
    .all();
  return results ?? [];
}

/** Rebuilds the validated enquiry from a stored row. */
export function enquiryFromRow(row) {
  const services = row.services.split(', ');
  return { fullName: row.full_name, mobile: row.mobile, description: row.description, services, service: row.services };
}
