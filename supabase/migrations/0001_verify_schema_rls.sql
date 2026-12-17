-- ============================================================================
-- SubTrack — Read-Only Post-Migration Verification Script
-- File: supabase/migrations/0001_verify_schema_rls.sql
-- ============================================================================
-- Purpose:
--   Run directly in Supabase Dashboard -> SQL Editor immediately after
--   executing `0001_initial_sync_schema.sql`.
--   This script is 100% READ-ONLY (single SELECT query; zero DDL/DML) so all
--   verification checks appear together in one result table in SQL Editor.
--
-- Expected result:
--   Every row returns `status = 'PASS'`. Any `'FAIL'` row shows `actual` vs
--   `expected` details to pinpoint what needs attention.
-- ============================================================================

with
expected_tables(tablename) as (
  values
    ('custom_platforms'),
    ('accounts'),
    ('subscriptions'),
    ('devices')
),
expected_soft_delete_tables(tablename) as (
  values
    ('custom_platforms'),
    ('accounts'),
    ('subscriptions')
),
expected_realtime_tables(tablename) as (
  values
    ('custom_platforms'),
    ('accounts'),
    ('subscriptions')
),
expected_policies(tablename, policyname, cmd) as (
  values
    ('custom_platforms', 'custom_platforms_select_own', 'SELECT'),
    ('custom_platforms', 'custom_platforms_insert_own', 'INSERT'),
    ('custom_platforms', 'custom_platforms_update_own', 'UPDATE'),
    ('accounts',         'accounts_select_own',         'SELECT'),
    ('accounts',         'accounts_insert_own',         'INSERT'),
    ('accounts',         'accounts_update_own',         'UPDATE'),
    ('subscriptions',    'subscriptions_select_own',    'SELECT'),
    ('subscriptions',    'subscriptions_insert_own',    'INSERT'),
    ('subscriptions',    'subscriptions_update_own',    'UPDATE'),
    ('devices',          'devices_select_own',          'SELECT'),
    ('devices',          'devices_insert_own',          'INSERT'),
    ('devices',          'devices_update_own',          'UPDATE'),
    ('devices',          'devices_delete_own',          'DELETE')
),
expected_indexes(tablename, indexname) as (
  values
    ('custom_platforms', 'custom_platforms_user_updated_idx'),
    ('accounts',         'accounts_user_updated_idx'),
    ('accounts',         'accounts_label_unique'),
    ('subscriptions',    'subscriptions_user_updated_idx'),
    ('subscriptions',    'subscriptions_account_idx'),
    ('devices',          'devices_user_updated_idx')
),
expected_triggers(tablename, tgname) as (
  values
    ('custom_platforms', 'trg_custom_platforms_audit'),
    ('accounts',         'trg_accounts_audit'),
    ('subscriptions',    'trg_subscriptions_audit'),
    ('devices',          'trg_devices_audit')
),
expected_constraints(tablename, conname) as (
  values
    ('accounts',      'accounts_id_user_id_uniq'),
    ('subscriptions', 'subscriptions_price_currency_pair_chk'),
    ('subscriptions', 'subscriptions_account_owner_fkey'),
    ('subscriptions', 'subscriptions_currency_chk'),
    ('subscriptions', 'subscriptions_reminder_offsets_chk'),
    ('devices',       'devices_platform_chk')
),
forbidden_columns(column_name) as (
  values
    ('session_key'),
    ('password'),
    ('cookie'),
    ('cookies'),
    ('access_token'),
    ('refresh_token'),
    ('auth_token'),
    ('secret'),
    ('local_icon_path'),
    ('last_read_at'),
    ('read_status'),
    ('local_updated_at'),
    ('dirty'),
    ('synced_at')
),
checks as (
  -- 1. Expected tables exist in public
  select
    1 as check_order,
    'schema' as category,
    'Expected tables exist in public' as check_name,
    count(t.tablename) = (select count(*) from expected_tables) as passed,
    coalesce(string_agg(t.tablename, ', ' order by t.tablename), '(none)') as actual,
    'accounts, custom_platforms, devices, subscriptions' as expected
  from expected_tables et
  left join pg_catalog.pg_tables t
    on t.schemaname = 'public'
   and t.tablename = et.tablename

  union all

  -- 2. Strict security boundary: no forbidden credential or local-only columns
  select
    2,
    'security',
    'No forbidden credential or local-only columns',
    count(c.column_name) = 0,
    coalesce(string_agg(c.table_name || '.' || c.column_name, ', ' order by c.table_name, c.column_name), '(none)'),
    '(none)'
  from information_schema.columns c
  join expected_tables et
    on c.table_schema = 'public'
   and c.table_name = et.tablename
  join forbidden_columns fc
    on lower(c.column_name) = fc.column_name

  union all

  -- 3. RLS enabled on all 4 tables
  select
    3,
    'rls',
    'Row Level Security enabled on all tables',
    count(*) filter (where t.rowsecurity is true) = (select count(*) from expected_tables),
    coalesce(
      string_agg(et.tablename || '=' || coalesce(t.rowsecurity::text, 'MISSING'), ', ' order by et.tablename),
      '(none)'
    ),
    'all 4 tables = true'
  from expected_tables et
  left join pg_catalog.pg_tables t
    on t.schemaname = 'public'
   and t.tablename = et.tablename

  union all

  -- 4. All 13 expected authenticated-only RLS policies exist
  select
    4,
    'rls',
    'All expected authenticated RLS policies exist',
    count(p.policyname) = (select count(*) from expected_policies),
    count(p.policyname)::text || '/' || (select count(*) from expected_policies)::text
      || case
           when count(p.policyname) < (select count(*) from expected_policies) then
             ' missing: ' || coalesce(
               string_agg(ep.tablename || '.' || ep.policyname, ', ' order by ep.tablename, ep.policyname)
                 filter (where p.policyname is null),
               ''
             )
           else ''
         end,
    (select count(*) from expected_policies)::text || '/' || (select count(*) from expected_policies)::text
      || ' policies scoped to {authenticated}'
  from expected_policies ep
  left join pg_catalog.pg_policies p
    on p.schemaname = 'public'
   and p.tablename = ep.tablename
   and p.policyname = ep.policyname
   and p.cmd = ep.cmd
   and p.roles = array['authenticated']::name[]

  union all

  -- 5. Zero RLS policies granted to anon or public
  select
    5,
    'rls',
    'No RLS policies exposed to anon or public',
    count(p.policyname) = 0,
    coalesce(string_agg(p.tablename || '.' || p.policyname, ', ' order by p.tablename, p.policyname), '(none)'),
    '(none)'
  from pg_catalog.pg_policies p
  join expected_tables et
    on p.schemaname = 'public'
   and p.tablename = et.tablename
  where 'anon'::name = any (p.roles)
     or 'public'::name = any (p.roles)

  union all

  -- 6. Zero table privileges for anon on all 4 tables
  select
    6,
    'privileges',
    'anon role has zero table privileges',
    (
      select count(*) from expected_tables et
      where to_regclass('public.' || et.tablename) is not null
    ) = (select count(*) from expected_tables)
    and count(*) filter (where has_priv) = 0,
    coalesce(
      string_agg(tablename || ':' || priv, ', ' order by tablename, priv) filter (where has_priv),
      '(none)'
    ),
    '(none)'
  from (
    select
      et.tablename,
      pr.priv,
      case
        when to_regclass('public.' || et.tablename) is null then true
        else pg_catalog.has_table_privilege('anon'::name, to_regclass('public.' || et.tablename)::oid, pr.priv)
      end as has_priv
    from expected_tables et
    cross join (
      values ('SELECT'), ('INSERT'), ('UPDATE'), ('DELETE'), ('TRUNCATE'), ('REFERENCES'), ('TRIGGER')
    ) as pr(priv)
  ) anon_privs

  union all

  -- 7. authenticated has SELECT/INSERT/UPDATE and NO hard DELETE on soft-delete synced tables
  select
    7,
    'privileges',
    'authenticated has SELECT/INSERT/UPDATE (no DELETE) on synced tables',
    bool_and(
      tbl_oid is not null
      and can_select
      and can_insert
      and can_update
      and not can_delete
    ),
    string_agg(
      tablename || '('
        || case when can_select then 'S' else '-' end
        || case when can_insert then 'I' else '-' end
        || case when can_update then 'U' else '-' end
        || case when can_delete then 'D' else '-' end
        || ')',
      ', ' order by tablename
    ),
    'accounts(SIU-), custom_platforms(SIU-), subscriptions(SIU-)'
  from (
    select
      st.tablename,
      to_regclass('public.' || st.tablename) as tbl_oid,
      coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.' || st.tablename)::oid, 'SELECT'), false) as can_select,
      coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.' || st.tablename)::oid, 'INSERT'), false) as can_insert,
      coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.' || st.tablename)::oid, 'UPDATE'), false) as can_update,
      coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.' || st.tablename)::oid, 'DELETE'), false) as can_delete
    from expected_soft_delete_tables st
  ) auth_sync_privs

  union all

  -- 8. authenticated has SELECT/INSERT/UPDATE/DELETE on public.devices
  select
    8,
    'privileges',
    'authenticated has SELECT/INSERT/UPDATE/DELETE on devices',
    to_regclass('public.devices') is not null
      and coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'SELECT'), false)
      and coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'INSERT'), false)
      and coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'UPDATE'), false)
      and coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'DELETE'), false),
    'devices('
      || case when coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'SELECT'), false) then 'S' else '-' end
      || case when coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'INSERT'), false) then 'I' else '-' end
      || case when coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'UPDATE'), false) then 'U' else '-' end
      || case when coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'DELETE'), false) then 'D' else '-' end
      || ')',
    'devices(SIUD)'

  union all

  -- 9. Audit trigger function exists with empty search_path and no anon EXECUTE
  select
    9,
    'triggers',
    'enforce_sync_audit_columns() has empty search_path & no anon EXECUTE',
    exists (
      select 1
      from pg_catalog.pg_proc p
      join pg_catalog.pg_namespace n on n.oid = p.pronamespace
      where n.nspname = 'public'
        and p.proname = 'enforce_sync_audit_columns'
        and exists (
          select 1
          from unnest(coalesce(p.proconfig, '{}'::text[])) cfg
          where cfg in ('search_path=', 'search_path=""')
        )
        and not pg_catalog.has_function_privilege('anon'::name, p.oid, 'EXECUTE')
    ),
    coalesce(
      (
        select 'proconfig=' || coalesce(array_to_string(p.proconfig, ','), '(none)')
          || ', anon_exec=' || pg_catalog.has_function_privilege('anon'::name, p.oid, 'EXECUTE')::text
        from pg_catalog.pg_proc p
        join pg_catalog.pg_namespace n on n.oid = p.pronamespace
        where n.nspname = 'public'
          and p.proname = 'enforce_sync_audit_columns'
        limit 1
      ),
      '(function missing)'
    ),
    'proconfig contains search_path=, anon_exec=false'

  union all

  -- 10. All 4 BEFORE INSERT OR UPDATE FOR EACH ROW triggers exist and are enabled
  select
    10,
    'triggers',
    'All 4 audit triggers exist and are enabled (BEFORE INSERT OR UPDATE)',
    count(t.tgname) = (select count(*) from expected_triggers),
    count(t.tgname)::text || '/' || (select count(*) from expected_triggers)::text
      || case
           when count(t.tgname) < (select count(*) from expected_triggers) then
             ' missing: ' || coalesce(
               string_agg(et.tablename || '.' || et.tgname, ', ' order by et.tablename)
                 filter (where t.tgname is null),
               ''
             )
           else ''
         end,
    (select count(*) from expected_triggers)::text || '/' || (select count(*) from expected_triggers)::text
      || ' enabled BEFORE INSERT OR UPDATE row triggers'
  from expected_triggers et
  left join (
    select c.relname as tablename, tr.tgname
    from pg_catalog.pg_trigger tr
    join pg_catalog.pg_class c on c.oid = tr.tgrelid
    join pg_catalog.pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and not tr.tgisinternal
      and tr.tgenabled <> 'D'
      and (tr.tgtype & 23) = 23
      and tr.tgfoid = to_regprocedure('public.enforce_sync_audit_columns()')
  ) t
    on t.tablename = et.tablename
   and t.tgname = et.tgname

  union all

  -- 11. Expected delta-sync, FK, and unique indexes exist
  select
    11,
    'indexes',
    'All expected delta-sync, FK, and unique indexes exist',
    count(i.indexname) = (select count(*) from expected_indexes),
    count(i.indexname)::text || '/' || (select count(*) from expected_indexes)::text
      || case
           when count(i.indexname) < (select count(*) from expected_indexes) then
             ' missing: ' || coalesce(
               string_agg(ei.indexname, ', ' order by ei.indexname) filter (where i.indexname is null),
               ''
             )
           else ''
         end,
    (select count(*) from expected_indexes)::text || '/' || (select count(*) from expected_indexes)::text || ' indexes present'
  from expected_indexes ei
  left join pg_catalog.pg_indexes i
    on i.schemaname = 'public'
   and i.tablename = ei.tablename
   and i.indexname = ei.indexname

  union all

  -- 12. Partial unique index accounts_label_unique enforces active-row uniqueness
  select
    12,
    'indexes',
    'accounts_label_unique is UNIQUE with WHERE (deleted_at IS NULL)',
    exists (
      select 1
      from pg_catalog.pg_index ix
      join pg_catalog.pg_class ic on ic.oid = ix.indexrelid
      join pg_catalog.pg_namespace n on n.oid = ic.relnamespace
      where n.nspname = 'public'
        and ic.relname = 'accounts_label_unique'
        and ix.indisunique
        and ix.indpred is not null
        and position('deleted_at is null' in lower(pg_catalog.pg_get_expr(ix.indpred, ix.indrelid))) > 0
    ),
    coalesce(
      (
        select indexdef
        from pg_catalog.pg_indexes
        where schemaname = 'public'
          and indexname = 'accounts_label_unique'
        limit 1
      ),
      '(missing)'
    ),
    'UNIQUE INDEX ... (user_id, platform_id, label) WHERE (deleted_at IS NULL)'

  union all

  -- 13. Key integrity constraints exist
  select
    13,
    'constraints',
    'Key check, unique, and composite FK constraints exist',
    count(c.conname) = (select count(*) from expected_constraints),
    count(c.conname)::text || '/' || (select count(*) from expected_constraints)::text
      || case
           when count(c.conname) < (select count(*) from expected_constraints) then
             ' missing: ' || coalesce(
               string_agg(ec.tablename || '.' || ec.conname, ', ' order by ec.tablename, ec.conname)
                 filter (where c.conname is null),
               ''
             )
           else ''
         end,
    (select count(*) from expected_constraints)::text || '/' || (select count(*) from expected_constraints)::text || ' constraints present'
  from expected_constraints ec
  left join (
    select cl.relname as tablename, con.conname
    from pg_catalog.pg_constraint con
    join pg_catalog.pg_class cl on cl.oid = con.conrelid
    join pg_catalog.pg_namespace n on n.oid = cl.relnamespace
    where n.nspname = 'public'
  ) c
    on c.tablename = ec.tablename
   and c.conname = ec.conname

  union all

  -- 14. Realtime publication membership (3 synced tables in, devices out)
  select
    14,
    'realtime',
    'supabase_realtime includes custom_platforms, accounts, subscriptions',
    count(pt.tablename) = (select count(*) from expected_realtime_tables)
      and not exists (
        select 1
        from pg_catalog.pg_publication_tables pt2
        where pt2.pubname = 'supabase_realtime'
          and pt2.schemaname = 'public'
          and pt2.tablename = 'devices'
      ),
    coalesce(string_agg(pt.tablename, ', ' order by pt.tablename), '(none)'),
    'accounts, custom_platforms, subscriptions (excluding devices)'
  from expected_realtime_tables ert
  left join pg_catalog.pg_publication_tables pt
    on pt.pubname = 'supabase_realtime'
   and pt.schemaname = 'public'
   and pt.tablename = ert.tablename
)
select
  check_order,
  category,
  check_name,
  case when passed then 'PASS' else 'FAIL' end as status,
  actual,
  expected
from checks
order by check_order;
