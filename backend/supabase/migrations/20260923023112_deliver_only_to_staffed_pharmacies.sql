-- Keep the public demonstration directory visible, but only count and target
-- pharmacies with a real verification timestamp and an active member.
-- The fixed timestamp marks the retained demonstration directory.

create or replace function public.count_nearby_participating_pharmacies(
  requested_latitude double precision,
  requested_longitude double precision,
  requested_radius_meters integer
)
returns bigint
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  request_point extensions.geography;
  pharmacy_count bigint;
begin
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

  select count(*)
  into pharmacy_count
  from public.pharmacies as pharmacy
  where is_participating
    and verified_at is not null
    and discontinued_at is null
    and verified_at <> timestamptz '2026-09-21 00:00:00+00'
    and exists (
      select 1 from public.pharmacy_members as member
      where member.pharmacy_id = pharmacy.id
        and member.membership_status = 'active'
    )
    and extensions.st_dwithin(location, request_point, requested_radius_meters);

  return pharmacy_count;
end;
$$;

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
    and pharmacy.verified_at <> timestamptz '2026-09-21 00:00:00+00'
    and exists (
      select 1 from public.pharmacy_members as member
      where member.pharmacy_id = pharmacy.id
        and member.membership_status = 'active'
    )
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
