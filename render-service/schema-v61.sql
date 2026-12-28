create extension if not exists pgcrypto;
create table if not exists users (
 id uuid primary key default gen_random_uuid(), email text unique not null, name text not null,
 password_hash text not null, password_salt text not null, role text not null default 'owner',
 plan text not null default 'free', created_at timestamptz not null default now()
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
 status text not null default 'pending', created_at timestamptz not null default now()
);
create index if not exists assets_owner_created_idx on assets(owner_id,created_at desc);
