-- ============================================================================
-- SubTrack — V2 Incremental Schema Migration (Categories, Quota & Bundles)
-- File: supabase/migrations/0002_v2_categories_quota_and_bundles.sql
-- ============================================================================
-- Execution target:
--   Paste and run directly in Supabase Dashboard -> SQL Editor (standard
--   project owner permissions; no Supabase CLI, secret key, or extra
--   extensions required). Prerequisite: `0001_initial_sync_schema.sql`.
--
-- Alignment:
--   - docs/architecture.md (§3.1, §3.2, §4, §13, §16)
--   - docs/supabase-setup.md (§2.4, §3)
--
-- Security boundary (strict — unchanged from 0001):
--   - Cloud tables store ONLY subscription-tracking metadata.
--   - `public.custom_platforms.read_channel` stores ONLY the channel type enum
--     (`sub_url` | `tpl_v2board` | `tpl_sspanel` | `api_key`); it NEVER stores
--     any subscription URL, API key, cookie, token, or password.
--   - All L1 secrets (VPN subscription URLs, DeepSeek API keys) and autofill
--     login credentials live exclusively in local OS Keychain
--     (`ThisDeviceOnly`) and are never synchronized to Supabase.
--   - Soft-delete baseline preserved: authenticated clients have SELECT/INSERT/
--     UPDATE on the 3 synced tables and NEVER hard DELETE.
-- ============================================================================

begin;

-- ----------------------------------------------------------------------------
-- 1. public.custom_platforms — Category & Read Channel Type Enum
-- ----------------------------------------------------------------------------

alter table public.custom_platforms
  add column if not exists category text not null default 'other';

alter table public.custom_platforms
  drop constraint if exists custom_platforms_category_chk;

alter table public.custom_platforms
  add constraint custom_platforms_category_chk
    check (category in ('ai_tools', 'video', 'music', 'vpn', 'other'));

comment on column public.custom_platforms.category is
  'V2 platform category enum: ai_tools | video | music | vpn | other. Legacy local values (ai -> ai_tools, storage -> other) are normalized on client before upload.';

-- SECURITY: Stores ONLY the read channel type enum. NEVER store any
-- subscription URL, API key, cookie, token, or password in this column.
alter table public.custom_platforms
  add column if not exists read_channel text;

alter table public.custom_platforms
  drop constraint if exists custom_platforms_read_channel_chk;

alter table public.custom_platforms
  add constraint custom_platforms_read_channel_chk
    check (
      read_channel is null
      or read_channel in ('sub_url', 'tpl_v2board', 'tpl_sspanel', 'api_key')
    );

comment on column public.custom_platforms.read_channel is
  'Read channel type enum ONLY (sub_url | tpl_v2board | tpl_sspanel | api_key). NEVER stores any subscription URL, API key, or password.';

-- ----------------------------------------------------------------------------
-- 2. public.subscriptions — Expanded Source, Bundles, No-Expiry & Quota Tuple
-- ----------------------------------------------------------------------------

-- 2.1 Expand data source enum with L1 direct-read sources (`subUrl`, `apiKey`)
alter table public.subscriptions
  drop constraint if exists subscriptions_source_chk;

alter table public.subscriptions
  add constraint subscriptions_source_chk
    check (source in ('manual', 'webReader', 'subUrl', 'apiKey', 'email'));

-- 2.2 Bundled subscriptions (excluded from monthly spend totals; reminders stay)
alter table public.subscriptions
  add column if not exists is_bundled boolean not null default false;

alter table public.subscriptions
  add column if not exists bundled_with text;

alter table public.subscriptions
  drop constraint if exists subscriptions_bundled_with_chk;

alter table public.subscriptions
  add constraint subscriptions_bundled_with_chk
    check (bundled_with is null or char_length(bundled_with) <= 100);

comment on column public.subscriptions.is_bundled is
  'True when this subscription is included as a perk/bundle (e.g., 88VIP); excluded from monthly cost totals while keeping due-date reminders.';

comment on column public.subscriptions.bundled_with is
  'Optional display label of the parent bundle (max 100 chars), e.g., 88VIP / Apple One.';

-- 2.3 Permanent / no-expiry flag (e.g., VPN Subscription-Userinfo expire=0 or PAYG balance)
alter table public.subscriptions
  add column if not exists no_expiry boolean not null default false;

comment on column public.subscriptions.no_expiry is
  'True when the plan has no fixed expiry date (e.g., VPN expire=0 traffic pack or prepaid API balance).';

-- 2.4 Integer quota 4-tuple (bytes | balance_minor | credits)
alter table public.subscriptions
  add column if not exists quota_unit text;

alter table public.subscriptions
  drop constraint if exists subscriptions_quota_unit_chk;

alter table public.subscriptions
  add constraint subscriptions_quota_unit_chk
    check (
      quota_unit is null
      or quota_unit in ('bytes', 'balance_minor', 'credits')
    );

alter table public.subscriptions
  add column if not exists quota_used bigint;

alter table public.subscriptions
  drop constraint if exists subscriptions_quota_used_chk;

alter table public.subscriptions
  add constraint subscriptions_quota_used_chk
    check (quota_used is null or quota_used >= 0);

alter table public.subscriptions
  add column if not exists quota_total bigint;

alter table public.subscriptions
  drop constraint if exists subscriptions_quota_total_chk;

alter table public.subscriptions
  add constraint subscriptions_quota_total_chk
    check (quota_total is null or quota_total >= 0);

alter table public.subscriptions
  add column if not exists quota_currency text;

alter table public.subscriptions
  drop constraint if exists subscriptions_quota_currency_chk;

alter table public.subscriptions
  add constraint subscriptions_quota_currency_chk
    check (quota_currency is null or quota_currency ~ '^[A-Z]{3}$');

-- 2.5 Null-safe cross-column quota invariants (coalesce avoids SQL NULL tri-state trap)
alter table public.subscriptions
  drop constraint if exists subscriptions_quota_currency_pair_chk;

alter table public.subscriptions
  add constraint subscriptions_quota_currency_pair_chk
    check ((coalesce(quota_unit, '') = 'balance_minor') = (quota_currency is not null));

alter table public.subscriptions
  drop constraint if exists subscriptions_quota_values_require_unit_chk;

alter table public.subscriptions
  add constraint subscriptions_quota_values_require_unit_chk
    check (quota_unit is not null or (quota_used is null and quota_total is null));

comment on column public.subscriptions.quota_unit is
  'Optional quota measurement unit: bytes (VPN traffic) | balance_minor (prepaid API balance in minor currency units) | credits (AI compute credits).';

comment on column public.subscriptions.quota_used is
  'Optional non-negative integer quota consumed in quota_unit.';

comment on column public.subscriptions.quota_total is
  'Optional non-negative integer total/remaining quota capacity in quota_unit.';

comment on column public.subscriptions.quota_currency is
  'ISO 4217 3-letter currency code; non-null if and only if quota_unit = balance_minor.';

-- ----------------------------------------------------------------------------
-- 3. Preserve 0001 Privilege & Soft-Delete Baseline
-- ----------------------------------------------------------------------------

revoke all on table
  public.custom_platforms,
  public.accounts,
  public.subscriptions,
  public.devices
from public, anon, authenticated;

-- Synced tables remain strictly soft-delete only (NO hard DELETE for authenticated).
grant select, insert, update on table
  public.custom_platforms,
  public.accounts,
  public.subscriptions
to authenticated;

-- Devices table allows device unregistration (Phase 2 FCM).
grant select, insert, update, delete on table
  public.devices
to authenticated;

-- Preserve service_role full access for administrative cascades.
grant all on table
  public.custom_platforms,
  public.accounts,
  public.subscriptions,
  public.devices
to service_role;

commit;
