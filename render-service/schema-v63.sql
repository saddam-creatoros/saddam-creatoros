[object Object]

create table if not exists processing_jobs (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references users(id) on delete cascade,
 kind text not null,
 status text not null default 'queued',
 progress integer not null default 0,
 payload jsonb not null default '{}'::jsonb,
 output jsonb,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index if not exists processing_jobs_owner_updated_idx on processing_jobs(owner_id, updated_at desc);
