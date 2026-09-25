begin;

create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(27);

select has_table('public', 'medicines', 'medicines table exists');
select col_is_pk('public', 'medicines', 'id', 'medicines.id is the primary key');
select has_index(
  'public',
  'medicines',
  'medicines_active_display_name_trgm_idx',
  'active display names have a trigram index'
);
select has_index(
  'public',
  'medicines',
  'medicines_active_ingredient_code_idx',
  'active ingredient codes have an index'
);
select policies_are(
  'public',
  'medicines',
  array['medicines_select_active'],
  'only the active-record select policy is exposed'
);
select is(
  has_table_privilege('anon', 'public.medicines', 'select'),
  true,
  'anonymous clients can read public medicine references'
);
select is(
  has_table_privilege('anon', 'public.medicines', 'insert'),
  false,
  'anonymous clients cannot write medicine references'
);
select is(
  has_table_privilege('anon', 'public.medicines', 'update'),
  false,
  'anonymous clients cannot update medicine references'
);
select is(
  has_table_privilege('anon', 'public.medicines', 'delete'),
  false,
  'anonymous clients cannot delete medicine references'
);
select is(
  has_table_privilege('authenticated', 'public.medicines', 'insert'),
  false,
  'authenticated clients cannot insert medicine references'
);
select is(
  has_table_privilege('authenticated', 'public.medicines', 'update'),
  false,
  'authenticated clients cannot update medicine references'
);
select is(
  has_table_privilege('authenticated', 'public.medicines', 'delete'),
  false,
  'authenticated clients cannot delete medicine references'
);

insert into public.medicines (
  product_code,
  display_name,
  ingredient_code,
  ingredient_name,
  category,
  mapping_confidence,
  data_source,
  data_source_version,
  discontinued_at
)
values
  (
    'YAKRI-PGTAP-ACTIVE',
    '야크리검증정',
    'YAKRI-INGREDIENT',
    '야크리검증성분',
    'non_prescription',
    'official',
    'test',
    'test-v1',
    null
  ),
  (
    'YAKRI-PGTAP-INACTIVE',
    '야크리검증중단정',
    'YAKRI-INGREDIENT',
    '야크리검증성분',
    'non_prescription',
    'official',
    'test',
    'test-v1',
    now()
  ),
  (
    'YAKRI-PGTAP-PERCENT',
    '야크리100%리터럴정',
    null,
    null,
    'unknown',
    'unverified',
    'test',
    'test-v1',
    null
  ),
  (
    'YAKRI-PGTAP-PERCENT-DECOY',
    '야크리1000리터럴정',
    null,
    null,
    'unknown',
    'unverified',
    'test',
    'test-v1',
    null
  ),
  (
    'YAKRI-PGTAP-UNDERSCORE',
    '야크리_경계정',
    null,
    null,
    'unknown',
    'unverified',
    'test',
    'test-v1',
    null
  ),
  (
    'YAKRI-PGTAP-UNDERSCORE-DECOY',
    '야크리X경계정',
    null,
    null,
    'unknown',
    'unverified',
    'test',
    'test-v1',
    null
  ),
  (
    'YAKRI-PGTAP-BACKSLASH',
    E'야크리\\역슬래시정',
    null,
    null,
    'unknown',
    'unverified',
    'test',
    'test-v1',
    null
  ),
  (
    'YAKRI-PGTAP-BACKSLASH-DECOY',
    '야크리역슬래시정',
    null,
    null,
    'unknown',
    'unverified',
    'test',
    'test-v1',
    null
  ),
  (
    'YAKRI-PGTAP-NULL-INGREDIENT',
    '널성분검색정',
    null,
    null,
    'unknown',
    'unverified',
    'test',
    'test-v1',
    null
  );

insert into public.medicines (
  product_code,
  display_name,
  category,
  mapping_confidence,
  data_source,
  data_source_version
)
select
  'YAKRI-PGTAP-LIMIT-' || lpad(item_number::text, 2, '0'),
  '야크리제한경계' || lpad(item_number::text, 2, '0') || '정',
  'unknown',
  'unverified',
  'test',
  'test-v1'
from generate_series(1, 55) as item_number;

set local role anon;

select results_eq(
  $$
    select product_code
    from public.medicines
    where product_code in ('YAKRI-PGTAP-ACTIVE', 'YAKRI-PGTAP-INACTIVE')
    order by product_code
  $$,
  $$ values ('YAKRI-PGTAP-ACTIVE'::text) $$,
  'RLS hides discontinued records'
);

select results_eq(
  $$
    select product_code, data_source
    from public.search_medicines('야크리검증', 20)
  $$,
  $$ values ('YAKRI-PGTAP-ACTIVE'::text, 'test'::text) $$,
  'search returns only the active matching record with its source'
);

select results_eq(
  $$ select product_code from public.search_medicines('100%', 20) $$,
  $$ values ('YAKRI-PGTAP-PERCENT'::text) $$,
  'percent is treated as a literal search character'
);

select results_eq(
  $$ select product_code from public.search_medicines('_경계', 20) $$,
  $$ values ('YAKRI-PGTAP-UNDERSCORE'::text) $$,
  'underscore is treated as a literal search character'
);

select results_eq(
  $$ select product_code from public.search_medicines(E'\\역슬래시', 20) $$,
  $$ values ('YAKRI-PGTAP-BACKSLASH'::text) $$,
  'backslash is treated as a literal search character'
);

select is(
  (select count(*) from public.search_medicines('', 20)),
  0::bigint,
  'empty searches return no rows'
);
select is(
  (select count(*) from public.search_medicines('   ', 20)),
  0::bigint,
  'whitespace-only searches return no rows'
);
select is(
  (select count(*) from public.search_medicines('야', 20)),
  0::bigint,
  'one-character searches return no rows'
);
select is(
  (select count(*) from public.search_medicines(null, 20)),
  0::bigint,
  'null searches return no rows'
);

select is(
  (select count(*) from public.search_medicines('제한경계', 999)),
  50::bigint,
  'result limits above 50 are clamped to 50'
);
select is(
  (select count(*) from public.search_medicines('제한경계', 0)),
  1::bigint,
  'a zero result limit is clamped to one'
);
select is(
  (select count(*) from public.search_medicines('제한경계', -10)),
  1::bigint,
  'negative result limits are clamped to one'
);
select is(
  (select count(*) from public.search_medicines('제한경계', null)),
  20::bigint,
  'a null result limit uses the default of 20'
);

select results_eq(
  $$ select product_code from public.search_medicines('널성분검색', 20) $$,
  $$ values ('YAKRI-PGTAP-NULL-INGREDIENT'::text) $$,
  'a null ingredient name does not prevent display-name search'
);

select is(
  (select count(*) from public.search_medicines('야크리검증중단', 20)),
  0::bigint,
  'search does not return inactive medicines'
);

select * from finish();
rollback;
