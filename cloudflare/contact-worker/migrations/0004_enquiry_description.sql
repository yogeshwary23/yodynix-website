-- The Contact page now asks for a short description instead of a company
-- name. `company` stays (always empty for new rows) so 0003 is not rewritten.
ALTER TABLE enquiries ADD COLUMN description TEXT NOT NULL DEFAULT '';
