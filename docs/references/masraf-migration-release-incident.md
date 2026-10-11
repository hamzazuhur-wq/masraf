# Masraf migration and release incident

## Durable lessons

Masraf migration work exposed two recurring failure classes:

1. **SQL was split inside a statement**
   - Symptoms: `unterminated dollar-quoted string`, syntax error near `ON`, or a fragment beginning with `ON c.workspace_id...`.
   - Root cause: a phone/dashboard copy operation treated a continuation line as a new query, or migration parts were cut inside a dollar-quoted function.
   - Corrective rule: each part must start at `CREATE`, `DROP`, `INSERT`, `ALTER`, or `NOTIFY` and must contain complete statements. Never split `CREATE FUNCTION`, `CREATE POLICY`, `CREATE TRIGGER`, or a dollar-quoted body.

2. **Trigger referenced a table that had not been created**
   - Symptom: `relation public.transactions does not exist`.
   - Root cause: trigger creation ran before table creation.
   - Corrective rule: extensions/types first; then workspaces, workspace_members, categories, transactions, notifications; then functions; then policies; then triggers; then Storage.

## Safe rerun pattern

- Functions: `CREATE OR REPLACE FUNCTION`.
- Policies: `DROP POLICY IF EXISTS ...` followed by a complete `CREATE POLICY ...`.
- Triggers: `DROP TRIGGER IF EXISTS ...` followed by a complete `CREATE TRIGGER ...`.
- Storage bucket: idempotent insert with `ON CONFLICT`.
- Reload PostgREST only after all definitions: `NOTIFY pgrst, 'reload schema';`.

## Release verification

After applying the target migration, build with explicit target values:

`flutter build apk --release --dart-define=SUPABASE_URL=<target-url> --dart-define=SUPABASE_PUBLISHABLE_KEY=<target-publishable-key>`

Verify the artifact is an APK, verify its size and ZIP/APK signature (`PK`), and inspect that the target Supabase URL is embedded. Do not send an upload URL until a fresh download returns the expected binary, not HTML and not `Content-Length: 0`.

## Project records

Keep a project-local bug ledger and configuration record. The configuration record should identify the target URL, variable names, Google callback, mobile deep link, widget deep link, required tables/RPCs/triggers/bucket, and the build checklist. Keep credentials and private provider secrets out of these records.
