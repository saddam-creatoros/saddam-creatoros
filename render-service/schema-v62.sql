create extension if not exists pgcrypto;

create table if not exists users (
 id uuid primary key default gen_random_uuid(), email text unique not null, name text not null,
 password_hash text not null, password_salt text not null, role text not null default 'owner',
 plan text not null default 'free', stripe_customer_id text unique, stripe_subscription_id text unique,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists projects (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references users(id) on delete cascade,
 name text not null, type text not null default 'video', data jsonb not null default '{}'::jsonb,
 version integer not null default 1, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index if not exists projects_owner_updated_idx on projects(owner_id,updated_at desc);
create table if not exists assets (
 id uuid primary key default gen_random_uuid(), owner_id uuid not null references users(id) on delete cascade,
 name text not null, mime_type text not null, size_bytes bigint not null default 0, storage_key text unique not null,
 status text not null default 'pending', etag text, uploaded_at timestamptz, created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index if not exists assets_owner_created_idx on assets(owner_id,created_at desc);
create table if not exists stripe_events (
 id text primary key, type text not null, received_at timestamptz not null default now()
);

alter table users add column if not exists stripe_customer_id text;
alter table users add column if not exists stripe_subscription_id text;
alter table users add column if not exists updated_at timestamptz not null default now();
alter table assets add column if not exists etag text;
alter table assets add column if not exists uploaded_at timestamptz;
alter table assets add column if not exists updated_at timestamptz not null default now();
create unique index if not exists users_stripe_customer_uidx on users(stripe_customer_id) where stripe_customer_id is not null;
create unique index if not exists users_stripe_subscription_uidx on users(stripe_subscription_id) where stripe_subscription_id is not null;
