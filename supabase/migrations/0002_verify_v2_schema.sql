-- ============================================================================
-- SubTrack — Read-Only Post-Migration Verification Script (V2 / 0002)
-- File: supabase/migrations/0002_verify_v2_schema.sql
-- ============================================================================
-- Purpose:
--   Run directly in Supabase Dashboard -> SQL Editor immediately after
--   executing `0002_v2_categories_quota_and_bundles.sql`.
--   This script is 100% READ-ONLY (single WITH ... SELECT query; zero writes)
--   so all V2 checks and 0001 baseline invariants return in one result table.
--
-- Expected result:
--   Every row returns `status = 'PASS'`. Any `'FAIL'` row shows `expected` vs
--   `actual` details to pinpoint what needs attention.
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
expected_triggers(tablename, tgname) as (
  values
    ('custom_platforms', 'trg_custom_platforms_audit'),
    ('accounts',         'trg_accounts_audit'),
    ('subscriptions',    'trg_subscriptions_audit'),
    ('devices',          'trg_devices_audit')
),
expected_v2_custom_platform_columns(column_name, data_type, is_nullable, expected_default) as (
  values
    ('category',     'text', 'NO',  'other'),
    ('read_channel', 'text', 'YES', null)
),
expected_v2_subscription_columns(column_name, data_type, is_nullable, expected_default) as (
  values
    ('is_bundled',     'boolean', 'NO',  'false'),
    ('bundled_with',   'text',    'YES', null),
    ('no_expiry',      'boolean', 'NO',  'false'),
    ('quota_unit',     'text',    'YES', null),
    ('quota_used',     'bigint',  'YES', null),
    ('quota_total',    'bigint',  'YES', null),
    ('quota_currency', 'text',    'YES', null)
),
expected_v2_constraints(tablename, conname) as (
  values
    ('custom_platforms', 'custom_platforms_category_chk'),
    ('custom_platforms', 'custom_platforms_read_channel_chk'),
    ('subscriptions',    'subscriptions_source_chk'),
    ('subscriptions',    'subscriptions_bundled_with_chk'),
    ('subscriptions',    'subscriptions_quota_unit_chk'),
    ('subscriptions',    'subscriptions_quota_used_chk'),
    ('subscriptions',    'subscriptions_quota_total_chk'),
    ('subscriptions',    'subscriptions_quota_currency_chk'),
    ('subscriptions',    'subscriptions_quota_currency_pair_chk'),
    ('subscriptions',    'subscriptions_quota_values_require_unit_chk')
),
forbidden_columns(column_name) as (
  values
    ('session_key'),
    ('password'),
    ('passwd'),
    ('cookie'),
    ('cookies'),
    ('token'),
    ('access_token'),
    ('refresh_token'),
    ('auth_token'),
    ('secret'),
    ('sub_url'),
    ('subscribe_url'),
    ('subscription_url'),
    ('api_key'),
    ('local_icon_path'),
    ('last_read_at'),
    ('read_status'),
    ('local_updated_at'),
    ('dirty'),
    ('synced_at')
),
cp_col_audit as (
  select
    ec.column_name,
    ec.data_type as exp_type,
    ec.is_nullable as exp_null,
    ec.expected_default as exp_def,
    c.data_type as act_type,
    c.is_nullable as act_null,
    c.column_default as act_def,
    (
      c.column_name is not null
      and c.data_type = ec.data_type
      and c.is_nullable = ec.is_nullable
      and (
        (ec.expected_default is null and c.column_default is null)
        or (
          ec.expected_default = 'other'
          and c.column_default is not null
          and lower(c.column_default) like '''other''%'
        )
      )
    ) as matched
  from expected_v2_custom_platform_columns ec
  left join information_schema.columns c
    on c.table_schema = 'public'
   and c.table_name = 'custom_platforms'
   and c.column_name = ec.column_name
),
sub_col_audit as (
  select
    ec.column_name,
    ec.data_type as exp_type,
    ec.is_nullable as exp_null,
    ec.expected_default as exp_def,
    c.data_type as act_type,
    c.is_nullable as act_null,
    c.column_default as act_def,
    (
      c.column_name is not null
      and c.data_type = ec.data_type
      and c.is_nullable = ec.is_nullable
      and (
        (ec.expected_default is null and c.column_default is null)
        or (
          ec.expected_default = 'false'
          and c.column_default is not null
          and lower(btrim(c.column_default)) in ('false', 'false::boolean')
        )
      )
    ) as matched
  from expected_v2_subscription_columns ec
  left join information_schema.columns c
    on c.table_schema = 'public'
   and c.table_name = 'subscriptions'
   and c.column_name = ec.column_name
),
v2_constraint_defs as (
  select
    cl.relname as tablename,
    con.conname,
    con.contype,
    con.convalidated,
    pg_catalog.pg_get_constraintdef(con.oid) as condef
  from pg_catalog.pg_constraint con
  join pg_catalog.pg_class cl on cl.oid = con.conrelid
  join pg_catalog.pg_namespace n on n.oid = cl.relnamespace
  where n.nspname = 'public'
    and con.contype = 'c'
),
checks as (
  -- V2-01. custom_platforms V2 columns (type, nullability, default)
  select
    1 as check_order,
    'V2-01' as check_id,
    'custom_platforms V2 columns (category, read_channel) match spec' as check_name,
    bool_and(matched) as passed,
    'category(text NOT NULL default other), read_channel(text NULL)' as expected,
    string_agg(
      column_name || '('
        || coalesce(act_type, 'MISSING')
        || ' ' || case when act_null = 'NO' then 'NOT NULL' when act_null = 'YES' then 'NULL' else '?' end
        || case when act_def is not null then ' default ' || act_def else '' end
        || ')',
      ', ' order by column_name
    ) as actual
  from cp_col_audit

  union all

  -- V2-02. subscriptions V2 columns (type, nullability, default)
  select
    2,
    'V2-02',
    'subscriptions V2 columns (bundles, no_expiry, quota 4-tuple) match spec',
    bool_and(matched),
    'bundled_with(text NULL), is_bundled(boolean NOT NULL default false), no_expiry(boolean NOT NULL default false), quota_currency(text NULL), quota_total(bigint NULL), quota_unit(text NULL), quota_used(bigint NULL)',
    string_agg(
      column_name || '('
        || coalesce(act_type, 'MISSING')
        || ' ' || case when act_null = 'NO' then 'NOT NULL' when act_null = 'YES' then 'NULL' else '?' end
        || case when act_def is not null then ' default ' || act_def else '' end
        || ')',
      ', ' order by column_name
    )
  from sub_col_audit

  union all

  -- V2-03. All 10 V2 check constraints exist and are validated
  select
    3,
    'V2-03',
    'All 10 V2 check constraints exist and are validated',
    count(cd.conname) filter (where cd.convalidated is true) = (select count(*) from expected_v2_constraints),
    (select count(*) from expected_v2_constraints)::text || '/' || (select count(*) from expected_v2_constraints)::text || ' validated CHECK constraints present',
    count(cd.conname) filter (where cd.convalidated is true)::text || '/' || (select count(*) from expected_v2_constraints)::text
      || case
           when count(cd.conname) filter (where cd.convalidated is true) < (select count(*) from expected_v2_constraints) then
             ' missing/invalid: ' || coalesce(
               string_agg(evc.tablename || '.' || evc.conname, ', ' order by evc.tablename, evc.conname)
                 filter (where cd.conname is null or cd.convalidated is not true),
               ''
             )
           else ''
         end
  from expected_v2_constraints evc
  left join v2_constraint_defs cd
    on cd.tablename = evc.tablename
   and cd.conname = evc.conname

  union all

  -- V2-04. subscriptions_source_chk allows manual, webReader, subUrl, apiKey, email
  select
    4,
    'V2-04',
    'subscriptions_source_chk includes subUrl and apiKey alongside baseline sources',
    exists (
      select 1
      from v2_constraint_defs cd
      where cd.tablename = 'subscriptions'
        and cd.conname = 'subscriptions_source_chk'
        and position('''manual''' in cd.condef) > 0
        and position('''webReader''' in cd.condef) > 0
        and position('''subUrl''' in cd.condef) > 0
        and position('''apiKey''' in cd.condef) > 0
        and position('''email''' in cd.condef) > 0
    ),
    'CHECK contains manual, webReader, subUrl, apiKey, email',
    coalesce(
      (
        select cd.condef
        from v2_constraint_defs cd
        where cd.tablename = 'subscriptions'
          and cd.conname = 'subscriptions_source_chk'
        limit 1
      ),
      '(missing)'
    )

  union all

  -- V2-05. custom_platforms category & read_channel enums match V2 spec
  select
    5,
    'V2-05',
    'custom_platforms category & read_channel check definitions match V2 enums',
    exists (
      select 1
      from v2_constraint_defs cd
      where cd.tablename = 'custom_platforms'
        and cd.conname = 'custom_platforms_category_chk'
        and position('''ai_tools''' in cd.condef) > 0
        and position('''video''' in cd.condef) > 0
        and position('''music''' in cd.condef) > 0
        and position('''vpn''' in cd.condef) > 0
        and position('''other''' in cd.condef) > 0
    )
    and exists (
      select 1
      from v2_constraint_defs cd
      where cd.tablename = 'custom_platforms'
        and cd.conname = 'custom_platforms_read_channel_chk'
        and position('''sub_url''' in cd.condef) > 0
        and position('''tpl_v2board''' in cd.condef) > 0
        and position('''tpl_sspanel''' in cd.condef) > 0
        and position('''api_key''' in cd.condef) > 0
    ),
    'category in (ai_tools,video,music,vpn,other); read_channel in (sub_url,tpl_v2board,tpl_sspanel,api_key)',
    coalesce(
      (
        select string_agg(cd.conname || '=' || cd.condef, ' ; ' order by cd.conname)
        from v2_constraint_defs cd
        where cd.tablename = 'custom_platforms'
          and cd.conname in ('custom_platforms_category_chk', 'custom_platforms_read_channel_chk')
      ),
      '(missing)'
    )

  union all

  -- V2-06. Cross-column quota constraints are null-safe (coalesce + unit guard)
  select
    6,
    'V2-06',
    'Cross-column quota invariants use null-safe coalesce & unit guard',
    exists (
      select 1
      from v2_constraint_defs cd
      where cd.tablename = 'subscriptions'
        and cd.conname = 'subscriptions_quota_currency_pair_chk'
        and position('coalesce' in lower(cd.condef)) > 0
        and position('balance_minor' in cd.condef) > 0
        and position('quota_currency' in lower(cd.condef)) > 0
    )
    and exists (
      select 1
      from v2_constraint_defs cd
      where cd.tablename = 'subscriptions'
        and cd.conname = 'subscriptions_quota_values_require_unit_chk'
        and position('quota_unit' in lower(cd.condef)) > 0
        and position('quota_used' in lower(cd.condef)) > 0
        and position('quota_total' in lower(cd.condef)) > 0
    ),
    'currency_pair uses coalesce+balance_minor+quota_currency; values_require_unit guards quota_used/quota_total',
    coalesce(
      (
        select string_agg(cd.conname || '=' || cd.condef, ' ; ' order by cd.conname)
        from v2_constraint_defs cd
        where cd.tablename = 'subscriptions'
          and cd.conname in (
            'subscriptions_quota_currency_pair_chk',
            'subscriptions_quota_values_require_unit_chk'
          )
      ),
      '(missing)'
    )

  union all

  -- V2-07. Strict security boundary: zero forbidden credential or local-only columns across public
  select
    7,
    'V2-07',
    'Zero forbidden credential or local-only columns across public schema',
    count(c.column_name) = 0,
    '(none)',
    coalesce(
      string_agg(c.table_name || '.' || c.column_name, ', ' order by c.table_name, c.column_name),
      '(none)'
    )
  from information_schema.columns c
  join forbidden_columns fc
    on c.table_schema = 'public'
   and lower(c.column_name) = fc.column_name

  union all

  -- V2-08. 0001 baseline: RLS enabled on all 4 tables and no anon/public policies
  select
    8,
    'V2-08',
    'Baseline: RLS enabled on all 4 tables with zero anon/public policies',
    (
      select count(*) filter (where t.rowsecurity is true) = (select count(*) from expected_tables)
      from expected_tables et
      left join pg_catalog.pg_tables t
        on t.schemaname = 'public'
       and t.tablename = et.tablename
    )
    and not exists (
      select 1
      from pg_catalog.pg_policies p
      join expected_tables et
        on p.schemaname = 'public'
       and p.tablename = et.tablename
      where 'anon'::name = any (p.roles)
         or 'public'::name = any (p.roles)
    ),
    'all 4 tables rowsecurity=true; 0 anon/public policies',
    (
      select coalesce(
        string_agg(et.tablename || '=' || coalesce(t.rowsecurity::text, 'MISSING'), ', ' order by et.tablename),
        '(none)'
      )
      from expected_tables et
      left join pg_catalog.pg_tables t
        on t.schemaname = 'public'
       and t.tablename = et.tablename
    )
    || '; anon_or_public_policies='
    || (
      select count(*)::text
      from pg_catalog.pg_policies p
      join expected_tables et
        on p.schemaname = 'public'
       and p.tablename = et.tablename
      where 'anon'::name = any (p.roles)
         or 'public'::name = any (p.roles)
    )

  union all

  -- V2-09. 0001 baseline: anon role has zero table privileges on all 4 tables
  select
    9,
    'V2-09',
    'Baseline: anon role has zero table privileges on all 4 tables',
    (
      select count(*) from expected_tables et
      where to_regclass('public.' || et.tablename) is not null
    ) = (select count(*) from expected_tables)
    and count(*) filter (where has_priv) = 0,
    '(none)',
    coalesce(
      string_agg(tablename || ':' || priv, ', ' order by tablename, priv) filter (where has_priv),
      '(none)'
    )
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

  -- V2-10. 0001 baseline: authenticated has S/I/U and NO D/T on 3 synced tables
  select
    10,
    'V2-10',
    'Baseline: authenticated has SELECT/INSERT/UPDATE and NO DELETE/TRUNCATE on synced tables',
    bool_and(
      tbl_oid is not null
      and can_select
      and can_insert
      and can_update
      and not can_delete
      and not can_truncate
    ),
    'accounts(SIU--), custom_platforms(SIU--), subscriptions(SIU--)',
    string_agg(
      tablename || '('
        || case when can_select then 'S' else '-' end
        || case when can_insert then 'I' else '-' end
        || case when can_update then 'U' else '-' end
        || case when can_delete then 'D' else '-' end
        || case when can_truncate then 'T' else '-' end
        || ')',
      ', ' order by tablename
    )
  from (
    select
      st.tablename,
      to_regclass('public.' || st.tablename) as tbl_oid,
      coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.' || st.tablename)::oid, 'SELECT'), false) as can_select,
      coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.' || st.tablename)::oid, 'INSERT'), false) as can_insert,
      coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.' || st.tablename)::oid, 'UPDATE'), false) as can_update,
      coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.' || st.tablename)::oid, 'DELETE'), false) as can_delete,
      coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.' || st.tablename)::oid, 'TRUNCATE'), false) as can_truncate
    from expected_soft_delete_tables st
  ) auth_sync_privs

  union all

  -- V2-11. 0001 baseline: authenticated has S/I/U/D (no T) on devices
  select
    11,
    'V2-11',
    'Baseline: authenticated has SELECT/INSERT/UPDATE/DELETE (no TRUNCATE) on devices',
    to_regclass('public.devices') is not null
      and coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'SELECT'), false)
      and coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'INSERT'), false)
      and coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'UPDATE'), false)
      and coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'DELETE'), false)
      and not coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'TRUNCATE'), false),
    'devices(SIUD-)',
    'devices('
      || case when coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'SELECT'), false) then 'S' else '-' end
      || case when coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'INSERT'), false) then 'I' else '-' end
      || case when coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'UPDATE'), false) then 'U' else '-' end
      || case when coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'DELETE'), false) then 'D' else '-' end
      || case when coalesce(pg_catalog.has_table_privilege('authenticated'::name, to_regclass('public.devices')::oid, 'TRUNCATE'), false) then 'T' else '-' end
      || ')'

  union all

  -- V2-12. 0001 baseline: all 4 audit triggers exist and are enabled
  select
    12,
    'V2-12',
    'Baseline: all 4 audit triggers enabled on enforce_sync_audit_columns()',
    count(t.tgname) = (select count(*) from expected_triggers)
      and exists (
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
    (select count(*) from expected_triggers)::text || '/' || (select count(*) from expected_triggers)::text
      || ' enabled row audit triggers (search_path=, no anon exec)',
    count(t.tgname)::text || '/' || (select count(*) from expected_triggers)::text
      || case
           when count(t.tgname) < (select count(*) from expected_triggers) then
             ' missing: ' || coalesce(
               string_agg(et.tablename || '.' || et.tgname, ', ' order by et.tablename)
                 filter (where t.tgname is null),
               ''
             )
           else ''
         end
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

  -- V2-13. 0001 baseline: supabase_realtime includes the 3 synced tables (not devices)
  select
    13,
    'V2-13',
    'Baseline: supabase_realtime includes custom_platforms, accounts, subscriptions',
    count(pt.tablename) = (select count(*) from expected_realtime_tables)
      and not exists (
        select 1
        from pg_catalog.pg_publication_tables pt2
        where pt2.pubname = 'supabase_realtime'
          and pt2.schemaname = 'public'
          and pt2.tablename = 'devices'
      ),
    'accounts, custom_platforms, subscriptions (excluding devices)',
    coalesce(string_agg(pt.tablename, ', ' order by pt.tablename), '(none)')
  from expected_realtime_tables ert
  left join pg_catalog.pg_publication_tables pt
    on pt.pubname = 'supabase_realtime'
   and pt.schemaname = 'public'
   and pt.tablename = ert.tablename
)
select
  check_id,
  check_name,
  case when passed then 'PASS' else 'FAIL' end as status,
  expected,
  actual
from checks
order by check_order;
