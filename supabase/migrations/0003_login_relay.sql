-- ============================================================================
-- SubTrack — short-lived sign-in relay (phone confirms, Mac signs in)
-- File: supabase/migrations/0003_login_relay.sql
-- ============================================================================
-- Run in Supabase Dashboard -> SQL Editor. Idempotent.
--
-- Used only by the `login-relay` Edge Function. A row holds the one-time PKCE
-- code of one sign-in for at most 10 minutes and is deleted when collected.
-- The code cannot be exchanged without the verifier kept on the Mac that
-- asked for the email. No email address, session or key is stored.
-- ============================================================================

begin;

create table if not exists public.login_relay (
  request_id text primary key check (request_id ~ '^[0-9a-f]{32}$'),
  auth_code text not null check (char_length(auth_code) between 16 and 128),
  created_at timestamptz not null default now()
);

comment on table public.login_relay is
  'One-time PKCE codes on their way from the confirming device to the Mac. Service role only.';

create index if not exists login_relay_created_at_idx
  on public.login_relay (created_at);

-- No policies on purpose: app users can neither read nor write this table.
alter table public.login_relay enable row level security;
revoke all on public.login_relay from public, anon, authenticated;
grant select, insert, delete on public.login_relay to service_role;

commit;
