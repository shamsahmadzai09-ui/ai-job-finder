# Cloudflare migration plan

## Target architecture

- Cloudflare Workers + Static Assets: serve the existing PWA and same-origin API.
- Cloudflare D1: relational application data.
- Cloudflare R2: private CV/document uploads after access-controlled download routes are implemented.
- Better Auth (planned): email/password and Google sign-in backed by D1. Do not ship custom password hashing or OAuth secrets in browser code.
- Cloudflare Workers Cron Triggers (planned): scheduled source checks after the source-permission rules and job-ingestion worker are ported.

## Safety and rollout rules

1. Work on the `cloudflare-migration` branch. Keep `main` unchanged until the replacement passes acceptance tests.
2. Keep the existing Supabase project and its data intact during migration.
3. Export and verify every required Supabase table before importing anything into D1.
4. Do not copy Supabase auth password hashes. Users will need a safe account migration or a fresh sign-in / account-recovery flow.
5. Every API endpoint handling private data must authenticate the session and enforce ownership in server-side SQL.
6. All AI, Google OAuth, email, and other provider secrets must be Worker secrets, never frontend files.
7. Only publish vacancies from sources whose permission state explicitly allows the relevant collection method.
8. Do not claim the migration is complete until D1 data counts, user flows, and mobile PWA tests match the old application.

## Current implementation in this branch

- Worker entry point: `src/index.js`
- Static asset configuration: `wrangler.jsonc`
- D1 starter schema: `migrations/0001_cloudflare_core.sql`
- API health endpoint: `GET /api/health`

The D1 database ID in `wrangler.jsonc` is intentionally a placeholder. Replace it only after creating the D1 database in the correct Cloudflare account.

## Next phases

### Phase 1 — Cloudflare account setup
- Create D1 database `ai-job-finder-db`.
- Paste its ID into `wrangler.jsonc`.
- Run local migrations and verify the schema.
- Connect GitHub to Cloudflare Workers Builds using this repository and the `cloudflare-migration` branch for preview only.

### Phase 2 — Authentication
- Integrate Better Auth for D1 with email/password and Google OAuth.
- Configure Google OAuth redirect URLs for the final Worker hostname.
- Store OAuth client secrets with Worker secrets.
- Implement session cookies, CSRF protections, rate limits, email verification, password reset, and account deletion.

### Phase 3 — Data migration
- Export profiles, profile items, job sources, source runs, jobs, organization candidates, site checks, vacancies, social account/post evidence, and other live tables from Supabase.
- Reconcile real column definitions and row counts with this D1 schema before import.
- Import in dependency order and compare counts and sample records.

### Phase 4 — API and frontend
- Replace browser Supabase queries with same-origin `/api/v1/*` endpoints.
- Keep all SQL access inside Worker modules.
- Add pagination, input validation, ownership checks, audit events, and rate limits.
- Port organization site checks and vacancy scanning to Workers with safe outbound URL validation and per-source permissions.
- Update the PWA service worker and Content Security Policy after Supabase is no longer used.

### Phase 5 — R2 and scheduled jobs
- Create a private R2 bucket for generated CVs and attachments.
- Use authenticated Worker routes for uploads/downloads; never make private CVs public.
- Add Cron Triggers only after resumable scanning, deduplication, and permission enforcement are tested.

### Phase 6 — Cutover
- Run a final export/import and reconciliation.
- Test signup, login, Google login, password recovery, profile save, job search, applications, CV generation, source scans, and offline shell on Android.
- Switch the production deployment only after approval and successful acceptance tests.
- Keep Supabase read-only as a rollback source until the new system has been stable and verified.

## Local development

1. Install Node.js LTS.
2. Run `npm install`.
3. Create a local D1 database with Wrangler and apply migrations using `npm run db:local`.
4. Run `npm run dev`.
5. Check `/api/health`. The API reports a database error until a working D1 binding is configured.

## Deployment

Do not deploy the migration branch as production. Connect it as a preview branch first. Cloudflare's Git-connected build creates preview deployments for custom branches, while the production branch remains separate.
