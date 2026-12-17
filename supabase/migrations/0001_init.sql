-- supabase/migrations/0001_init.sql
create extension if not exists "pgcrypto";

-- 用户自建平台
create table public.custom_platforms (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  monogram text,
  icon_emoji text,                             -- 自选图片只存本机，不同步
  homepage_url text,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.accounts (
  id uuid primary key,                         -- 客户端生成
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  platform_id text not null,                   -- 内置平台 slug（见 §3.3）或 custom_platforms.id::text
  label text not null check (char_length(label) <= 60),
  note text check (char_length(note) <= 500),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table public.subscriptions (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  account_id uuid not null references public.accounts(id) on delete cascade,
  plan_name text not null default '',
  price_minor bigint check (price_minor >= 0),
  currency char(3),
  cycle_unit text not null check (cycle_unit in ('day','week','month','year')),
  cycle_count int not null default 1 check (cycle_count between 1 and 120),
  anchor_date date not null,
  next_due_date date not null,
  auto_renew boolean not null default true,
  status text not null default 'active' check (status in ('active','cancelled','expired','paused')),
  source text not null default 'manual' check (source in ('manual','webReader','email')),
  manual_fields text[] not null default '{}',
  reminder_offsets smallint[],                 -- null = 用设备全局设置
  note text check (char_length(note) <= 1000),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

-- 设备（FCM token），第一阶段只建表不使用
create table public.devices (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  platform text not null,               -- ios | macos | android | windows
  fcm_token text,
  updated_at timestamptz not null default now()
);

create index on public.accounts (user_id, updated_at);
create unique index accounts_label_unique on public.accounts (user_id, platform_id, label) where deleted_at is null;
create index on public.subscriptions (user_id, updated_at);

-- updated_at 一律以服务端时间为准
create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$ begin new.updated_at := now(); return new; end $$;
create trigger t_accounts before insert or update on public.accounts
  for each row execute function public.touch_updated_at();
create trigger t_subs before insert or update on public.subscriptions
  for each row execute function public.touch_updated_at();
create trigger t_cplat before insert or update on public.custom_platforms
  for each row execute function public.touch_updated_at();
create trigger t_devices before insert or update on public.devices
  for each row execute function public.touch_updated_at();

-- RLS
alter table public.custom_platforms enable row level security;
alter table public.accounts         enable row level security;
alter table public.subscriptions    enable row level security;
alter table public.devices          enable row level security;

create policy own_rows on public.custom_platforms for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy own_rows on public.accounts for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy own_rows on public.subscriptions for all
  using (user_id = auth.uid()
         and exists (select 1 from public.accounts a where a.id = account_id and a.user_id = auth.uid()))
  with check (user_id = auth.uid()
         and exists (select 1 from public.accounts a where a.id = account_id and a.user_id = auth.uid()));
create policy own_rows on public.devices for all
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Realtime
alter publication supabase_realtime add table public.accounts, public.subscriptions, public.custom_platforms;
