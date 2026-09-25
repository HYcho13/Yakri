-- 문의 대상 약국 수에 상한(30곳)을 둔다.
--
-- 배경
--   `create_pharmacy_inquiry`는 반경 내 참여 약국을 전부 `inquiry_targets`에 삽입했고
--   대상 수 상한이 없었다. 참여 약국이 소수일 때는 문제가 없었으나, 전국 약국을 참여
--   상태로 전환하자 강남역 반경 3km에서 619곳이 한 트랜잭션에 삽입되는 것이 확인됐다.
--   문의 상세 화면도 이 대상을 전부 거리순으로 불러오므로 함께 무거워진다.
--
-- 변경
--   거리순 정렬은 그대로 두고 `limit 30`만 추가한다. 가장 가까운 30곳에만 문의가 간다.
--   상한을 서버에서 고정한다(클라이언트 파라미터로 열지 않는다). 호출자가 임의로 큰 값을
--   요구해 대량 삽입을 유발하지 못하게 하기 위함이다.
--
-- 가드레일
--   정렬 기준은 거리 단일축 그대로이므로 `LEGAL_GUARDRAILS.md`의 "객관적인 거리순" 조항을
--   바꾸지 않는다. 특정 약국을 우대하거나 경제적 대가로 순서를 바꾸지 않는다.
--
-- 주의
--   `20260918125437`이 `pg_get_functiondef` + `replace`로 이 함수를 제자리 수정해
--   제품명 검증을 200자에서 500자로 넓혔다. 아래 본문은 그 결과(500자)를 반영한 것이다.
--   사전 가드로 원격 상태가 기대와 다르면 즉시 중단시킨다.

do $guard$
declare
  function_definition text;
begin
  select pg_get_functiondef(
    'public.create_pharmacy_inquiry(jsonb,integer,double precision,double precision)'::regprocedure
  ) into function_definition;

  if function_definition like '%limit 30%' then
    raise exception 'create_pharmacy_inquiry already limits inquiry targets';
  end if;

  if function_definition not like '%not between 1 and 500%' then
    raise exception
      'create_pharmacy_inquiry is not at the expected 500-char baseline; review 20260918125437 before applying';
  end if;
end;
$guard$;

create or replace function public.create_pharmacy_inquiry(
  medicine_items jsonb,
  requested_radius_meters integer,
  requested_latitude double precision,
  requested_longitude double precision
)
returns public.inquiries
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  request_point extensions.geography;
  created_inquiry public.inquiries;
  target_count integer;
  max_targets constant integer := 30;
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;

  if not exists (
    select 1
    from public.profiles as profile
    where profile.id = caller_id
      and profile.deleted_at is null
  ) then
    raise exception 'active_profile_required' using errcode = '42501';
  end if;

  if (
    select count(distinct agreement.document_type)
    from public.user_agreements as agreement
    where agreement.user_id = caller_id
      and agreement.document_type in ('service_terms', 'privacy_policy')
      and agreement.withdrawn_at is null
  ) <> 2 then
    raise exception 'required_agreements_missing' using errcode = '42501';
  end if;

  if medicine_items is null
    or jsonb_typeof(medicine_items) <> 'array'
    or jsonb_array_length(medicine_items) < 1
    or jsonb_array_length(medicine_items) > 20 then
    raise exception 'medicine_items_must_have_1_to_20_entries' using errcode = '22023';
  end if;

  if exists (
    select 1
    from jsonb_array_elements(medicine_items) item
    where jsonb_typeof(item) <> 'object'
      or coalesce(char_length(btrim(item ->> 'displayName')), 0) not between 1 and 500
      or coalesce(char_length(nullif(btrim(item ->> 'productCode'), '')), 0) > 40
      or coalesce(char_length(nullif(btrim(item ->> 'ingredientCode'), '')), 0) > 40
      or coalesce(char_length(nullif(btrim(item ->> 'dosageForm'), '')), 0) > 120
      or coalesce(char_length(nullif(btrim(item ->> 'strength'), '')), 0) > 120
  ) then
    raise exception 'invalid_medicine_item' using errcode = '22023';
  end if;

  if exists (
    select 1
    from jsonb_array_elements(medicine_items) item
    cross join lateral jsonb_object_keys(item) item_key
    where item_key not in (
      'displayName',
      'productCode',
      'ingredientCode',
      'dosageForm',
      'strength'
    )
  ) then
    raise exception 'unknown_medicine_item_field' using errcode = '22023';
  end if;

  if requested_latitude is null
    or requested_latitude < -90
    or requested_latitude > 90
    or requested_longitude is null
    or requested_longitude < -180
    or requested_longitude > 180 then
    raise exception 'invalid_location' using errcode = '22023';
  end if;

  if requested_radius_meters is null
    or requested_radius_meters < 500
    or requested_radius_meters > 5000 then
    raise exception 'invalid_radius' using errcode = '22023';
  end if;

  request_point := extensions.st_setsrid(
    extensions.st_makepoint(requested_longitude, requested_latitude),
    4326
  )::extensions.geography;

  insert into public.inquiries (user_id, radius_meters)
  values (caller_id, requested_radius_meters)
  returning * into created_inquiry;

  insert into public.inquiry_items (
    inquiry_id,
    item_position,
    display_name,
    product_code,
    ingredient_code,
    dosage_form,
    strength
  )
  select
    created_inquiry.id,
    (entry.item_order - 1)::smallint,
    btrim(entry.item ->> 'displayName'),
    nullif(btrim(entry.item ->> 'productCode'), ''),
    nullif(btrim(entry.item ->> 'ingredientCode'), ''),
    nullif(btrim(entry.item ->> 'dosageForm'), ''),
    nullif(btrim(entry.item ->> 'strength'), '')
  from jsonb_array_elements(medicine_items) with ordinality as entry(item, item_order);

  insert into public.inquiry_targets (
    inquiry_id,
    pharmacy_id,
    distance_meters
  )
  select
    created_inquiry.id,
    pharmacy.id,
    round(extensions.st_distance(pharmacy.location, request_point))::integer
  from public.pharmacies as pharmacy
  where pharmacy.is_participating
    and pharmacy.verified_at is not null
    and pharmacy.discontinued_at is null
    and extensions.st_dwithin(
      pharmacy.location,
      request_point,
      requested_radius_meters
    )
  order by
    extensions.st_distance(pharmacy.location, request_point),
    pharmacy.id
  limit max_targets;

  get diagnostics target_count = row_count;

  if target_count = 0 then
    raise exception 'no_participating_pharmacy' using errcode = 'P0001';
  end if;

  return created_inquiry;
end;
$$;

comment on function public.create_pharmacy_inquiry(
  jsonb,
  integer,
  double precision,
  double precision
) is
  '인증·필수 동의를 확인하고 정확한 좌표를 저장하지 않은 채 반경 내 참여 약국 중 '
  '가장 가까운 30곳에 문의를 생성한다. 정렬은 거리 단일축이며 약국 간 우대는 없다.';
