-- PostgreSQL 16+ draft schema for the production migration.
-- Apply through a migration tool after the backend and tenancy model are confirmed.

create extension if not exists pgcrypto;

create table workspaces (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table content_items (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references workspaces(id) on delete cascade,
  external_id text,
  title text not null,
  source text not null,
  author text,
  published_at timestamptz,
  source_url text,
  original_text text,
  source_object_key text,
  score numeric(5,2) check (score between 0 and 100),
  status text not null default 'new',
  extracted_data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (workspace_id, source, external_id)
);

create index content_items_workspace_created_idx
  on content_items (workspace_id, created_at desc);
create index content_items_workspace_status_idx
  on content_items (workspace_id, status);

create table tags (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references workspaces(id) on delete cascade,
  name text not null,
  created_at timestamptz not null default now(),
  unique (workspace_id, name)
);

create table content_item_tags (
  content_item_id uuid not null references content_items(id) on delete cascade,
  tag_id uuid not null references tags(id) on delete cascade,
  primary key (content_item_id, tag_id)
);

create table topics (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references workspaces(id) on delete cascade,
  title text,
  mode text not null,
  selection jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table topic_content_items (
  topic_id uuid not null references topics(id) on delete cascade,
  content_item_id uuid not null references content_items(id) on delete cascade,
  primary key (topic_id, content_item_id)
);

create table articles (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references workspaces(id) on delete cascade,
  topic_id uuid references topics(id) on delete set null,
  title text not null,
  mode text not null,
  status text not null default 'draft',
  current_version integer not null default 1 check (current_version > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index articles_workspace_updated_idx
  on articles (workspace_id, updated_at desc);

create table article_versions (
  id uuid primary key default gen_random_uuid(),
  article_id uuid not null references articles(id) on delete cascade,
  version integer not null check (version > 0),
  outline text,
  markdown text not null default '',
  rendered_html text not null default '',
  created_by uuid,
  created_at timestamptz not null default now(),
  unique (article_id, version)
);

create table media_assets (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references workspaces(id) on delete cascade,
  article_id uuid references articles(id) on delete set null,
  kind text not null,
  object_key text not null,
  mime_type text not null,
  byte_size bigint not null check (byte_size >= 0),
  sha256 text,
  width integer,
  height integer,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  unique (workspace_id, object_key)
);

create table rule_versions (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references workspaces(id) on delete cascade,
  rule_type text not null,
  version integer not null check (version > 0),
  config jsonb not null,
  is_active boolean not null default false,
  created_at timestamptz not null default now(),
  unique (workspace_id, rule_type, version)
);

create unique index rule_versions_one_active_idx
  on rule_versions (workspace_id, rule_type)
  where is_active;

create table jobs (
  id uuid primary key default gen_random_uuid(),
  workspace_id uuid not null references workspaces(id) on delete cascade,
  job_type text not null,
  status text not null default 'queued',
  idempotency_key text,
  input jsonb not null default '{}'::jsonb,
  output jsonb not null default '{}'::jsonb,
  error_message text,
  attempt_count integer not null default 0 check (attempt_count >= 0),
  created_at timestamptz not null default now(),
  started_at timestamptz,
  finished_at timestamptz,
  unique (workspace_id, idempotency_key)
);

