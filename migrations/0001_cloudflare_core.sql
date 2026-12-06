-- AI Job Finder Cloudflare D1 foundation.
-- User identifiers are TEXT so they can be supplied by the future auth adapter.
-- All private-data API routes must enforce ownership server-side.

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS profiles (
  id TEXT PRIMARY KEY,
  first_name TEXT,
  last_name TEXT,
  father_name TEXT,
  birth_date TEXT,
  origin_province TEXT,
  current_province TEXT,
  current_address TEXT,
  phone TEXT,
  contact_email TEXT,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE IF NOT EXISTS profile_items (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  item_type TEXT NOT NULL CHECK (item_type IN ('education','skill','language','experience','certificate','project')),
  position INTEGER NOT NULL DEFAULT 0,
  data_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);
CREATE INDEX IF NOT EXISTS profile_items_owner_type_position
  ON profile_items(user_id, item_type, position);

CREATE TABLE IF NOT EXISTS user_settings (
  user_id TEXT PRIMARY KEY,
  preferred_provinces_json TEXT NOT NULL DEFAULT '[]',
  preferred_sectors_json TEXT NOT NULL DEFAULT '[]',
  preferred_employment_types_json TEXT NOT NULL DEFAULT '[]',
  include_remote INTEGER NOT NULL DEFAULT 1,
  notifications_enabled INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE IF NOT EXISTS job_sources (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  source_url TEXT NOT NULL,
  source_type TEXT NOT NULL DEFAULT 'official_website',
  permission_status TEXT NOT NULL DEFAULT 'pending'
    CHECK (permission_status IN ('pending','allowed','denied','manual_only')),
  enabled INTEGER NOT NULL DEFAULT 0,
  configuration_json TEXT NOT NULL DEFAULT '{}',
  last_checked_at TEXT,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);
CREATE INDEX IF NOT EXISTS job_sources_permission_enabled
  ON job_sources(permission_status, enabled);

CREATE TABLE IF NOT EXISTS job_source_runs (
  id TEXT PRIMARY KEY,
  source_id TEXT,
  status TEXT NOT NULL DEFAULT 'queued',
  started_at TEXT,
  finished_at TEXT,
  discovered_count INTEGER NOT NULL DEFAULT 0,
  imported_count INTEGER NOT NULL DEFAULT 0,
  skipped_count INTEGER NOT NULL DEFAULT 0,
  error_count INTEGER NOT NULL DEFAULT 0,
  summary_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);
CREATE INDEX IF NOT EXISTS job_source_runs_source_created
  ON job_source_runs(source_id, created_at DESC);

CREATE TABLE IF NOT EXISTS jobs (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  organization TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  requirements_json TEXT NOT NULL DEFAULT '[]',
  province TEXT,
  city TEXT,
  employment_type TEXT NOT NULL DEFAULT 'full_time',
  remote_allowed INTEGER NOT NULL DEFAULT 0,
  eligible_from_afghanistan INTEGER NOT NULL DEFAULT 1,
  sector TEXT,
  source_name TEXT NOT NULL,
  source_url TEXT NOT NULL,
  external_id TEXT,
  published_at TEXT,
  application_deadline TEXT,
  status TEXT NOT NULL DEFAULT 'draft'
    CHECK (status IN ('draft','published','expired')),
  content_hash TEXT,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);
CREATE UNIQUE INDEX IF NOT EXISTS jobs_source_external_id_unique
  ON jobs(source_name, external_id) WHERE external_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS jobs_content_hash_unique
  ON jobs(content_hash) WHERE content_hash IS NOT NULL;
CREATE INDEX IF NOT EXISTS jobs_status_deadline
  ON jobs(status, application_deadline);
CREATE INDEX IF NOT EXISTS jobs_location
  ON jobs(province, city);
CREATE INDEX IF NOT EXISTS jobs_published_date
  ON jobs(published_at DESC);

CREATE TABLE IF NOT EXISTS organization_candidates (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  website_url TEXT,
  sector TEXT,
  country TEXT DEFAULT 'Afghanistan',
  verification_status TEXT NOT NULL DEFAULT 'needs_review',
  permission_status TEXT NOT NULL DEFAULT 'pending',
  hiring_status TEXT NOT NULL DEFAULT 'unknown',
  data_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);
CREATE INDEX IF NOT EXISTS organization_candidates_status
  ON organization_candidates(verification_status, permission_status, hiring_status);

CREATE TABLE IF NOT EXISTS organization_site_checks (
  id TEXT PRIMARY KEY,
  organization_id TEXT NOT NULL,
  checked_url TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending',
  http_status INTEGER,
  checked_at TEXT,
  evidence_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);
CREATE INDEX IF NOT EXISTS organization_site_checks_org_date
  ON organization_site_checks(organization_id, checked_at DESC);

CREATE TABLE IF NOT EXISTS organization_vacancies (
  id TEXT PRIMARY KEY,
  organization_id TEXT NOT NULL,
  job_title TEXT NOT NULL,
  vacancy_url TEXT NOT NULL,
  vacancy_status TEXT NOT NULL DEFAULT 'needs_review',
  date_posted TEXT,
  valid_through TEXT,
  evidence_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);
CREATE INDEX IF NOT EXISTS organization_vacancies_org_status
  ON organization_vacancies(organization_id, vacancy_status);

CREATE TABLE IF NOT EXISTS organization_social_accounts (
  id TEXT PRIMARY KEY,
  organization_id TEXT NOT NULL,
  platform TEXT NOT NULL,
  account_url TEXT NOT NULL,
  verification_status TEXT NOT NULL DEFAULT 'needs_review',
  data_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE IF NOT EXISTS organization_social_posts (
  id TEXT PRIMARY KEY,
  organization_id TEXT NOT NULL,
  account_id TEXT,
  post_url TEXT NOT NULL,
  post_text TEXT,
  posted_at TEXT,
  evidence_json TEXT NOT NULL DEFAULT '{}',
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);

CREATE TABLE IF NOT EXISTS job_matches (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  job_id TEXT NOT NULL,
  score REAL NOT NULL DEFAULT 0 CHECK (score >= 0 AND score <= 100),
  eligible INTEGER NOT NULL DEFAULT 0,
  score_breakdown_json TEXT NOT NULL DEFAULT '{}',
  explanation TEXT NOT NULL DEFAULT '',
  missing_requirements_json TEXT NOT NULL DEFAULT '[]',
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  UNIQUE(user_id, job_id)
);
CREATE INDEX IF NOT EXISTS job_matches_owner_score
  ON job_matches(user_id, score DESC);

CREATE TABLE IF NOT EXISTS applications (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  job_id TEXT,
  status TEXT NOT NULL DEFAULT 'saved'
    CHECK (status IN ('saved','preparing','submitted','interview','rejected','withdrawn','offer')),
  notes TEXT,
  applied_at TEXT,
  reminder_at TEXT,
  job_title_snapshot TEXT,
  organization_snapshot TEXT,
  source_url_snapshot TEXT,
  deadline_snapshot TEXT,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  UNIQUE(user_id, job_id)
);
CREATE INDEX IF NOT EXISTS applications_owner_updated
  ON applications(user_id, updated_at DESC);

CREATE TABLE IF NOT EXISTS application_events (
  id TEXT PRIMARY KEY,
  application_id TEXT NOT NULL,
  user_id TEXT NOT NULL,
  event_type TEXT NOT NULL,
  old_status TEXT,
  new_status TEXT,
  note TEXT,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);
CREATE INDEX IF NOT EXISTS application_events_owner_date
  ON application_events(user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS generated_documents (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  job_id TEXT,
  document_type TEXT NOT NULL CHECK (document_type IN ('cv','cover_letter','email_draft')),
  title TEXT NOT NULL,
  content TEXT NOT NULL DEFAULT '',
  generation_method TEXT NOT NULL DEFAULT 'template',
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now')),
  updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);
CREATE INDEX IF NOT EXISTS generated_documents_owner_date
  ON generated_documents(user_id, updated_at DESC);

CREATE TABLE IF NOT EXISTS notifications (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL,
  notification_type TEXT NOT NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL DEFAULT '',
  target_path TEXT,
  read_at TEXT,
  created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ','now'))
);
CREATE INDEX IF NOT EXISTS notifications_owner_date
  ON notifications(user_id, created_at DESC);
