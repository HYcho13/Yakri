drop function public.search_medicines(text, integer);

create function public.search_medicines(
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
  data_source text,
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
    medicine.data_source,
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
