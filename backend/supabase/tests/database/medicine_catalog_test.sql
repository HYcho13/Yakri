begin;

create extension if not exists pgtap with schema extensions;
set local search_path = public, extensions;

select plan(9);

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
  );

set local role anon;

select results_eq(
  $$
    select product_code
    from public.medicines
    where product_code like 'YAKRI-PGTAP-%'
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

select * from finish();
rollback;
