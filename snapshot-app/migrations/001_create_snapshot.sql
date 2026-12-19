create table if not exists banking_snapshot (
  id integer primary key default 1 check (id = 1),
  payload jsonb not null,
  updated_at timestamptz not null,
  stored_at timestamptz not null default now()
);

create table if not exists snapshot_refresh (
  id integer primary key default 1 check (id = 1),
  requested_at timestamptz,
  completed_at timestamptz
);
