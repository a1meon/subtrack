-- ============================================================================
-- SubTrack — Initial Offline Sync Schema & Row Level Security Migration
-- File: supabase/migrations/0001_initial_sync_schema.sql
-- ============================================================================
-- Execution target:
--   Paste and run directly in Supabase Dashboard -> SQL Editor (standard
--   project owner permissions; no Supabase CLI or extra extensions required).
--
-- Alignment:
--   - docs/architecture.md (§3.1, §3.2, §4, §5, §8, §9, §16)
--   - lib/data/local/tables.dart & app_database.dart (Drift local schema)
--   - lib/domain/entities/ & lib/domain/services/draft_validation.dart
--
-- Security boundary (strict):
--   - Cloud tables store ONLY subscription-tracking metadata.
--   - NEVER store platform login credentials, passwords, cookies, WebView
--     session data, or platform access/refresh tokens in any cloud table.
--   - Local-only fields excluded by design:
--       * accounts: session_key, last_read_at, read_status, local_updated_at
--       * custom_platforms: local_icon_path, local_updated_at
--       * subscriptions: local_updated_at
--       * local sync bookkeeping: dirty, synced_at
--       * device_settings (global reminder settings, theme, etc.)
--   - Note: public.devices.fcm_token is reserved solely for Phase 2 push
--     notification delivery (unused in Phase 1) and is not a platform login
--     credential.
--
-- Sync timestamp convention:
--   - Postgres column `updated_at` is server-authoritative (enforced by a
--     BEFORE INSERT OR UPDATE trigger using `pg_catalog.now()`).
--   - Local Drift tables map remote `updated_at` <-> local `server_updated_at`
--     and keep `local_updated_at` strictly on-device.
--   - Synced tables (`custom_platforms`, `accounts`, `subscriptions`) use
--     soft-delete tombstones (`deleted_at`); authenticated clients do NOT have
--     hard DELETE privileges on these three tables so offline devices always
--     receive deletion tombstones during delta sync.
-- ============================================================================

begin;

-- ----------------------------------------------------------------------------
-- 1. Tables
-- ----------------------------------------------------------------------------

-- 1.1 User-created platforms (built-in catalog ships with the app & reader rules)
create table if not exists public.custom_platforms (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null
    constraint custom_platforms_name_chk
      check (char_length(btrim(name)) between 1 and 100),
  monogram text
    constraint custom_platforms_monogram_chk
      check (monogram is null or char_length(monogram) between 1 and 8),
  icon_emoji text
    constraint custom_platforms_icon_emoji_chk
      check (icon_emoji is null or char_length(icon_emoji) <= 32),
  homepage_url text
    constraint custom_platforms_homepage_url_chk
      check (homepage_url is null or char_length(homepage_url) <= 500),
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now(),
  deleted_at timestamptz
);

comment on table public.custom_platforms is
  'User-created platforms synced across devices. Local icon paths and brand colors derived from name hash stay on-device.';

-- 1.2 User accounts on a platform (no session_key, cookies, or credentials)
create table if not exists public.accounts (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  platform_id text not null
    constraint accounts_platform_id_chk
      check (char_length(btrim(platform_id)) between 1 and 100),
  label text not null
    constraint accounts_label_chk
      check (char_length(btrim(label)) >= 1 and char_length(label) <= 60),
  note text
    constraint accounts_note_chk
      check (note is null or char_length(note) <= 500),
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now(),
  deleted_at timestamptz,
  -- Supports composite FK from subscriptions to prevent cross-user account links.
  constraint accounts_id_user_id_uniq unique (id, user_id)
);

comment on table public.accounts is
  'Platform account metadata synced across devices. WebView session_key, last_read_at, and read_status are strictly local-only.';

-- 1.3 Subscriptions (per-subscription reminder_offsets synced per Scheme A;
--     device-wide reminder settings remain strictly local-only)
create table if not exists public.subscriptions (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  account_id uuid not null,
  plan_name text not null default ''
    constraint subscriptions_plan_name_chk
      check (char_length(plan_name) <= 120),
  price_minor bigint
    constraint subscriptions_price_minor_chk
      check (price_minor is null or price_minor >= 0),
  currency text
    constraint subscriptions_currency_chk
      check (currency is null or currency ~ '^[A-Z]{3}$'),
  cycle_unit text not null
    constraint subscriptions_cycle_unit_chk
      check (cycle_unit in ('day', 'week', 'month', 'year')),
  cycle_count integer not null default 1
    constraint subscriptions_cycle_count_chk
      check (cycle_count between 1 and 120),
  anchor_date date not null,
  next_due_date date not null,
  auto_renew boolean not null default true,
  status text not null default 'active'
    constraint subscriptions_status_chk
      check (status in ('active', 'cancelled', 'expired', 'paused')),
  source text not null default 'manual'
    constraint subscriptions_source_chk
      check (source in ('manual', 'webReader', 'email')),
  manual_fields text[] not null default '{}'::text[]
    constraint subscriptions_manual_fields_chk
      check (
        coalesce(array_ndims(manual_fields), 1) = 1
        and array_position(manual_fields, null::text) is null
      ),
  reminder_offsets smallint[]
    constraint subscriptions_reminder_offsets_chk
      check (
        reminder_offsets is null
        or (
          coalesce(array_ndims(reminder_offsets), 1) = 1
          and cardinality(reminder_offsets) <= 30
          and array_position(reminder_offsets, null::smallint) is null
          and 0 <= all (reminder_offsets)
          and 365 >= all (reminder_offsets)
        )
      ),
  note text
    constraint subscriptions_note_chk
      check (note is null or char_length(note) <= 1000),
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now(),
  deleted_at timestamptz,
  -- Unknown price invariant: price_minor and currency must both be null or both set.
  constraint subscriptions_price_currency_pair_chk
    check ((price_minor is null) = (currency is null)),
  -- Ownership-preserving FK: a subscription can only reference an account owned by the same user.
  constraint subscriptions_account_owner_fkey
    foreign key (account_id, user_id)
    references public.accounts (id, user_id)
    on delete cascade
);

comment on table public.subscriptions is
  'Subscription records synced across devices. Maps remote updated_at to local server_updated_at; reminder_offsets null means inherit device-local global settings.';

-- 1.4 Devices (reserved for Phase 2 FCM push notifications; unused in Phase 1)
create table if not exists public.devices (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  platform text not null
    constraint devices_platform_chk
      check (platform in ('ios', 'macos', 'android', 'windows')),
  fcm_token text
    constraint devices_fcm_token_chk
      check (fcm_token is null or char_length(fcm_token) <= 4096),
  created_at timestamptz not null default pg_catalog.now(),
  updated_at timestamptz not null default pg_catalog.now()
);

comment on table public.devices is
  'Reserved for Phase 2 FCM push notification tokens. Unused in Phase 1 (local notifications only).';

-- ----------------------------------------------------------------------------
-- 2. Indexes (Delta Sync, Uniqueness & Foreign Key Lookups)
-- ----------------------------------------------------------------------------

-- Incremental delta-sync indexes: `WHERE updated_at > cursor` scoped per user
create index if not exists custom_platforms_user_updated_idx
  on public.custom_platforms (user_id, updated_at);

create index if not exists accounts_user_updated_idx
  on public.accounts (user_id, updated_at);

create index if not exists subscriptions_user_updated_idx
  on public.subscriptions (user_id, updated_at);

create index if not exists devices_user_updated_idx
  on public.devices (user_id, updated_at);

-- Active-row partial unique index: account label is unique per (user, platform)
-- while allowing soft-deleted account labels to be reused.
create unique index if not exists accounts_label_unique
  on public.accounts (user_id, platform_id, label)
  where deleted_at is null;

-- Supports account-scoped lookups and cascading deletes on subscriptions.
create index if not exists subscriptions_account_idx
  on public.subscriptions (account_id);

-- ----------------------------------------------------------------------------
-- 3. Server-Authoritative Timestamp & Immutability Trigger
-- ----------------------------------------------------------------------------
-- Note on pg_catalog.now() vs timezone('utc', now()):
--   PostgreSQL `timestamptz` always stores an exact UTC instant internally.
--   Using `pg_catalog.now()` (returns `timestamptz`) avoids any session-TimeZone
--   shift that would occur when assigning `timezone('utc', now())` (which
--   returns `timestamp without time zone`) back into a `timestamptz` column.
--   `set search_path = ''` prevents search_path hijacking and satisfies
--   Supabase Database Linter security checks.

create or replace function public.enforce_sync_audit_columns()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_now timestamptz := pg_catalog.now();
begin
  if tg_op = 'INSERT' then
    new.created_at := v_now;
    new.updated_at := v_now;
  elsif tg_op = 'UPDATE' then
    if new.id is distinct from old.id then
      raise exception 'id is immutable'
        using errcode = '42501';
    end if;
    if new.user_id is distinct from old.user_id then
      raise exception 'user_id is immutable'
        using errcode = '42501';
    end if;
    new.created_at := old.created_at;
    new.updated_at := v_now;
  end if;
  return new;
end;
$$;

revoke all on function public.enforce_sync_audit_columns() from public, anon;
grant execute on function public.enforce_sync_audit_columns() to authenticated, service_role;

drop trigger if exists trg_custom_platforms_audit on public.custom_platforms;
create trigger trg_custom_platforms_audit
  before insert or update on public.custom_platforms
  for each row execute function public.enforce_sync_audit_columns();

drop trigger if exists trg_accounts_audit on public.accounts;
create trigger trg_accounts_audit
  before insert or update on public.accounts
  for each row execute function public.enforce_sync_audit_columns();

drop trigger if exists trg_subscriptions_audit on public.subscriptions;
create trigger trg_subscriptions_audit
  before insert or update on public.subscriptions
  for each row execute function public.enforce_sync_audit_columns();

drop trigger if exists trg_devices_audit on public.devices;
create trigger trg_devices_audit
  before insert or update on public.devices
  for each row execute function public.enforce_sync_audit_columns();

-- ----------------------------------------------------------------------------
-- 4. Table Privileges (Zero Access for anon/public; Soft-Delete for Synced Tables)
-- ----------------------------------------------------------------------------

-- Revoke Supabase default table privileges (which grant ALL on new public tables
-- to both `anon` and `authenticated`) before applying explicit least-privilege grants.
revoke all on table
  public.custom_platforms,
  public.accounts,
  public.subscriptions,
  public.devices
from public, anon, authenticated;

-- Synced tables use soft-delete tombstones (`deleted_at`): authenticated clients
-- may SELECT, INSERT, and UPDATE (including setting `deleted_at`), never hard DELETE.
grant select, insert, update on table
  public.custom_platforms,
  public.accounts,
  public.subscriptions
to authenticated;

-- Devices table has no soft-delete column; Phase 2 clients may unregister devices.
grant select, insert, update, delete on table
  public.devices
to authenticated;

-- Keep full privileges for service_role (admin / account erasure cascades).
grant all on table
  public.custom_platforms,
  public.accounts,
  public.subscriptions,
  public.devices
to service_role;

-- ----------------------------------------------------------------------------
-- 5. Row Level Security (Explicit Per-Command Policies for `authenticated`)
-- ----------------------------------------------------------------------------
-- Wrapping `auth.uid()` in `(select auth.uid())` enables PostgreSQL InitPlan
-- caching per query (Supabase RLS performance best practice).

alter table public.custom_platforms enable row level security;
alter table public.accounts         enable row level security;
alter table public.subscriptions    enable row level security;
alter table public.devices          enable row level security;

-- 5.1 public.custom_platforms (soft-delete only: no DELETE policy)
drop policy if exists own_rows on public.custom_platforms;
drop policy if exists custom_platforms_select_own on public.custom_platforms;
drop policy if exists custom_platforms_insert_own on public.custom_platforms;
drop policy if exists custom_platforms_update_own on public.custom_platforms;

create policy custom_platforms_select_own
  on public.custom_platforms
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy custom_platforms_insert_own
  on public.custom_platforms
  for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy custom_platforms_update_own
  on public.custom_platforms
  for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- 5.2 public.accounts (soft-delete only: no DELETE policy)
drop policy if exists own_rows on public.accounts;
drop policy if exists accounts_select_own on public.accounts;
drop policy if exists accounts_insert_own on public.accounts;
drop policy if exists accounts_update_own on public.accounts;

create policy accounts_select_own
  on public.accounts
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy accounts_insert_own
  on public.accounts
  for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy accounts_update_own
  on public.accounts
  for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- 5.3 public.subscriptions (soft-delete only: no DELETE policy)
-- Note: Ownership of `account_id` is enforced both by composite FK
-- `(account_id, user_id) -> public.accounts(id, user_id)` and by `WITH CHECK`.
-- `SELECT` stays simple `(select auth.uid()) = user_id` for fast Realtime fan-out.
-- Notice `WITH CHECK` intentionally does NOT require `a.deleted_at is null` so
-- clients can push subscription tombstones after soft-deleting the parent account.
drop policy if exists own_rows on public.subscriptions;
drop policy if exists subscriptions_select_own on public.subscriptions;
drop policy if exists subscriptions_insert_own on public.subscriptions;
drop policy if exists subscriptions_update_own on public.subscriptions;

create policy subscriptions_select_own
  on public.subscriptions
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy subscriptions_insert_own
  on public.subscriptions
  for insert
  to authenticated
  with check (
    (select auth.uid()) = user_id
    and exists (
      select 1
      from public.accounts a
      where a.id = account_id
        and a.user_id = (select auth.uid())
    )
  );

create policy subscriptions_update_own
  on public.subscriptions
  for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check (
    (select auth.uid()) = user_id
    and exists (
      select 1
      from public.accounts a
      where a.id = account_id
        and a.user_id = (select auth.uid())
    )
  );

-- 5.4 public.devices (Phase 2 FCM: includes DELETE for device unregistration)
drop policy if exists own_rows on public.devices;
drop policy if exists devices_select_own on public.devices;
drop policy if exists devices_insert_own on public.devices;
drop policy if exists devices_update_own on public.devices;
drop policy if exists devices_delete_own on public.devices;

create policy devices_select_own
  on public.devices
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy devices_insert_own
  on public.devices
  for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy devices_update_own
  on public.devices
  for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy devices_delete_own
  on public.devices
  for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- ----------------------------------------------------------------------------
-- 6. Supabase Realtime Publication (Idempotent)
-- ----------------------------------------------------------------------------
-- Only the three synced user-data tables join `supabase_realtime`; `devices`
-- does not need Realtime broadcasts.

do $$
declare
  v_table text;
begin
  if exists (select 1 from pg_catalog.pg_publication where pubname = 'supabase_realtime') then
    foreach v_table in array array['custom_platforms', 'accounts', 'subscriptions'] loop
      if not exists (
        select 1
        from pg_catalog.pg_publication_tables
        where pubname = 'supabase_realtime'
          and schemaname = 'public'
          and tablename = v_table
      ) then
        execute format('alter publication supabase_realtime add table public.%I', v_table);
      end if;
    end loop;
  end if;
end;
$$;

commit;
