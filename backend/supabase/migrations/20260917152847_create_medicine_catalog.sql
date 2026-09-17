create extension if not exists pg_trgm with schema extensions;

create table public.medicines (
  id bigint generated always as identity primary key,
  product_code text not null,
  display_name text not null,
  ingredient_code text,
  ingredient_name text,
  dosage_form text,
  strength text,
  manufacturer text,
  category text not null default 'unknown',
  mapping_confidence text not null default 'unverified',
  data_source text not null,
  data_source_version text not null,
  synced_at timestamptz not null default now(),
  discontinued_at timestamptz,
  constraint medicines_product_code_unique unique (product_code),
  constraint medicines_product_code_length
    check (char_length(btrim(product_code)) between 1 and 40),
  constraint medicines_display_name_length
    check (char_length(btrim(display_name)) between 1 and 200),
  constraint medicines_ingredient_code_length
    check (
      ingredient_code is null
      or char_length(btrim(ingredient_code)) between 1 and 40
    ),
  constraint medicines_category
    check (category in ('prescription', 'non_prescription', 'unknown')),
  constraint medicines_mapping_confidence
    check (mapping_confidence in ('official', 'unverified')),
  constraint medicines_official_mapping_has_code
    check (mapping_confidence <> 'official' or ingredient_code is not null),
  constraint medicines_data_source_length
    check (char_length(btrim(data_source)) between 1 and 80),
  constraint medicines_data_source_version_length
    check (char_length(btrim(data_source_version)) between 1 and 80)
);

comment on table public.medicines is
  '식약처·심평원 공공데이터 기반 약품 기준정보. 대체조제 가능 여부나 추천을 판정하지 않는다.';
comment on column public.medicines.ingredient_code is
  '공식 출처에서 확인된 성분 코드. 같은 코드라도 대체 가능 여부는 현장 약사가 판단한다.';
comment on column public.medicines.mapping_confidence is
  'official은 공식 성분 코드가 확인된 항목, unverified는 성분 연결 미확인 항목이다.';

create index medicines_active_ingredient_code_idx
  on public.medicines (ingredient_code)
  where discontinued_at is null and ingredient_code is not null;

create index medicines_active_display_name_trgm_idx
  on public.medicines
  using gin (display_name extensions.gin_trgm_ops)
  where discontinued_at is null;

create index medicines_active_ingredient_name_trgm_idx
  on public.medicines
  using gin (ingredient_name extensions.gin_trgm_ops)
  where discontinued_at is null and ingredient_name is not null;

alter table public.medicines enable row level security;

revoke all on table public.medicines from public, anon, authenticated;
grant select on table public.medicines to anon, authenticated;

create policy medicines_select_active
  on public.medicines
  for select
  to anon, authenticated
  using (discontinued_at is null);

create or replace function public.search_medicines(
  search_query text,
  result_limit integer default 20
)
returns table (
  product_code text,
  display_name text,
  ingredient_code text,
  ingredient_name text,
  dosage_form text,
  strength text,
  manufacturer text,
  category text,
  mapping_confidence text,
  data_source_version text,
  synced_at timestamptz
)
language sql
stable
security invoker
set search_path = ''
as $$
  with input as (
    select
      btrim(search_query) as raw_query,
      replace(
        replace(
          replace(btrim(search_query), E'\\', E'\\\\'),
          '%',
          E'\\%'
        ),
        '_',
        E'\\_'
      ) as escaped_query,
      least(greatest(coalesce(result_limit, 20), 1), 50) as limited_count
  )
  select
    medicine.product_code,
    medicine.display_name,
    medicine.ingredient_code,
    medicine.ingredient_name,
    medicine.dosage_form,
    medicine.strength,
    medicine.manufacturer,
    medicine.category,
    medicine.mapping_confidence,
    medicine.data_source_version,
    medicine.synced_at
  from public.medicines as medicine
  cross join input
  where medicine.discontinued_at is null
    and char_length(input.raw_query) >= 2
    and (
      medicine.display_name ilike '%' || input.escaped_query || '%' escape E'\\'
      or medicine.ingredient_name ilike '%' || input.escaped_query || '%' escape E'\\'
    )
  order by
    case
      when lower(medicine.display_name) = lower(input.raw_query) then 0
      when lower(medicine.display_name) like lower(input.escaped_query) || '%' escape E'\\' then 1
      else 2
    end,
    greatest(
      extensions.similarity(medicine.display_name, input.raw_query),
      extensions.similarity(coalesce(medicine.ingredient_name, ''), input.raw_query)
    ) desc,
    medicine.display_name,
    medicine.product_code
  limit (select limited_count from input);
$$;

comment on function public.search_medicines(text, integer) is
  '활성 약품명·성분명을 검색한다. 결과는 공공 기준정보이며 조제·대체 가능 판정이 아니다.';

revoke all on function public.search_medicines(text, integer)
  from public, anon, authenticated;
grant execute on function public.search_medicines(text, integer)
  to anon, authenticated;
