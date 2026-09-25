create extension if not exists postgis with schema extensions;

create table public.pharmacies (
  id uuid primary key default gen_random_uuid(),
  source_pharmacy_id text not null unique,
  display_name text not null,
  address text not null,
  phone_number text,
  location extensions.geography(point, 4326) not null,
  is_participating boolean not null default false,
  verified_at timestamptz,
  data_source text not null,
  data_source_version text not null,
  synced_at timestamptz not null default now(),
  discontinued_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint pharmacies_source_id_length
    check (char_length(btrim(source_pharmacy_id)) between 1 and 120),
  constraint pharmacies_display_name_length
    check (char_length(btrim(display_name)) between 1 and 120),
  constraint pharmacies_address_length
    check (char_length(btrim(address)) between 1 and 300),
  constraint pharmacies_phone_length
    check (phone_number is null or char_length(btrim(phone_number)) between 1 and 30),
  constraint pharmacies_data_source_length
    check (char_length(btrim(data_source)) between 1 and 80),
  constraint pharmacies_data_source_version_length
    check (char_length(btrim(data_source_version)) between 1 and 80),
  constraint pharmacies_participation_requires_verification
    check (not is_participating or verified_at is not null)
);

comment on table public.pharmacies is
  '공공데이터 기반 약국 정보와 Yakri 참여 상태. 환자 위치나 재고를 저장하지 않는다.';
comment on column public.pharmacies.source_pharmacy_id is
  '공식 원천이 제공하는 약국 식별자. 사용자·약국 클라이언트의 권한 판정에는 사용하지 않는다.';

create table public.pharmacy_members (
  pharmacy_id uuid not null references public.pharmacies (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  member_role text not null default 'staff',
  membership_status text not null default 'active',
  created_at timestamptz not null default now(),
  revoked_at timestamptz,
  primary key (pharmacy_id, user_id),
  constraint pharmacy_members_role
    check (member_role in ('owner', 'staff')),
  constraint pharmacy_members_status
    check (membership_status in ('active', 'revoked')),
  constraint pharmacy_members_revocation_consistency
    check (
      (membership_status = 'active' and revoked_at is null)
      or (membership_status = 'revoked' and revoked_at is not null)
    )
);

comment on table public.pharmacy_members is
  '검증된 약국과 로그인 계정의 권한 연결. user_metadata는 권한 판단에 사용하지 않는다.';

create table public.inquiries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  radius_meters integer not null,
  status text not null default 'open',
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '10 minutes'),
  closed_at timestamptz,
  constraint inquiries_radius_range
    check (radius_meters between 500 and 5000),
  constraint inquiries_status
    check (status in ('open', 'completed', 'cancelled', 'expired')),
  constraint inquiries_expiry_after_creation
    check (expires_at > created_at),
  constraint inquiries_closed_state
    check (
      (status = 'open' and closed_at is null)
      or (status <> 'open' and closed_at is not null)
    )
);

comment on table public.inquiries is
  '환자가 전송한 약국 문의. 정확한 사용자 좌표, 전화번호, 처방전 원본은 저장하지 않는다.';

create table public.inquiry_items (
  id bigint generated always as identity primary key,
  inquiry_id uuid not null references public.inquiries (id) on delete cascade,
  item_position smallint not null,
  display_name text not null,
  product_code text,
  ingredient_code text,
  dosage_form text,
  strength text,
  created_at timestamptz not null default now(),
  constraint inquiry_items_position_range
    check (item_position between 0 and 19),
  constraint inquiry_items_display_name_length
    check (char_length(btrim(display_name)) between 1 and 200),
  constraint inquiry_items_product_code_length
    check (product_code is null or char_length(btrim(product_code)) between 1 and 40),
  constraint inquiry_items_ingredient_code_length
    check (ingredient_code is null or char_length(btrim(ingredient_code)) between 1 and 40),
  constraint inquiry_items_dosage_form_length
    check (dosage_form is null or char_length(btrim(dosage_form)) between 1 and 120),
  constraint inquiry_items_strength_length
    check (strength is null or char_length(btrim(strength)) between 1 and 120),
  constraint inquiry_items_inquiry_position_unique
    unique (inquiry_id, item_position),
  constraint inquiry_items_inquiry_id_id_unique
    unique (inquiry_id, id)
);

comment on table public.inquiry_items is
  '사용자가 직접 확인한 약품 텍스트 스냅샷. 서버에는 처방전 이미지나 OCR 원문 전체를 저장하지 않는다.';

create table public.inquiry_targets (
  inquiry_id uuid not null references public.inquiries (id) on delete cascade,
  pharmacy_id uuid not null references public.pharmacies (id) on delete cascade,
  distance_meters integer not null,
  created_at timestamptz not null default now(),
  primary key (inquiry_id, pharmacy_id),
  constraint inquiry_targets_distance_nonnegative
    check (distance_meters >= 0)
);

comment on table public.inquiry_targets is
  '서버가 계산한 문의 대상 약국과 거리. 환자 정확 좌표는 계산 후 저장하지 않는다.';

create table public.pharmacy_responses (
  id uuid primary key default gen_random_uuid(),
  inquiry_id uuid not null,
  pharmacy_id uuid not null,
  status text not null,
  responded_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '10 minutes'),
  updated_at timestamptz not null default now(),
  constraint pharmacy_responses_target_fkey
    foreign key (inquiry_id, pharmacy_id)
    references public.inquiry_targets (inquiry_id, pharmacy_id)
    on delete cascade,
  constraint pharmacy_responses_status
    check (
      status in (
        'all_available',
        'partial',
        'consultation_possible',
        'unavailable',
        'checking'
      )
    ),
  constraint pharmacy_responses_expiry_after_response
    check (expires_at > responded_at),
  constraint pharmacy_responses_inquiry_pharmacy_unique
    unique (inquiry_id, pharmacy_id),
  constraint pharmacy_responses_inquiry_id_id_unique
    unique (inquiry_id, id)
);

comment on table public.pharmacy_responses is
  '대상 약국 구성원이 직접 제출한 응답. 응답 시각과 만료 시각을 함께 보관한다.';

create table public.pharmacy_response_items (
  response_id uuid not null,
  inquiry_id uuid not null,
  inquiry_item_id bigint not null,
  status text not null,
  consultation_candidate_product_code text,
  consultation_candidate_display_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (response_id, inquiry_item_id),
  constraint pharmacy_response_items_response_fkey
    foreign key (inquiry_id, response_id)
    references public.pharmacy_responses (inquiry_id, id)
    on delete cascade,
  constraint pharmacy_response_items_inquiry_item_fkey
    foreign key (inquiry_id, inquiry_item_id)
    references public.inquiry_items (inquiry_id, id)
    on delete cascade,
  constraint pharmacy_response_items_status
    check (status in ('available', 'consultation_possible', 'unavailable', 'checking')),
  constraint pharmacy_response_items_candidate_code_length
    check (
      consultation_candidate_product_code is null
      or char_length(btrim(consultation_candidate_product_code)) between 1 and 40
    ),
  constraint pharmacy_response_items_candidate_name_length
    check (
      consultation_candidate_display_name is null
      or char_length(btrim(consultation_candidate_display_name)) between 1 and 200
    ),
  constraint pharmacy_response_items_candidate_only_for_consultation
    check (
      status = 'consultation_possible'
      or (
        consultation_candidate_product_code is null
        and consultation_candidate_display_name is null
      )
    )
);

comment on table public.pharmacy_response_items is
  '문의 약품별 약국 수동 응답. 후보 정보는 상담 참고용이며 대체조제 가능 판정이 아니다.';

create index pharmacies_active_location_gist_idx
  on public.pharmacies using gist (location)
  where is_participating and discontinued_at is null;
create index pharmacy_members_user_active_idx
  on public.pharmacy_members (user_id, pharmacy_id)
  where membership_status = 'active';
create index inquiries_user_created_idx
  on public.inquiries (user_id, created_at desc);
create index inquiries_open_expiry_idx
  on public.inquiries (expires_at)
  where status = 'open';
create index inquiry_items_inquiry_id_idx
  on public.inquiry_items (inquiry_id);
create index inquiry_targets_pharmacy_inquiry_idx
  on public.inquiry_targets (pharmacy_id, inquiry_id);
create index pharmacy_responses_inquiry_distance_join_idx
  on public.pharmacy_responses (inquiry_id, pharmacy_id);
create index pharmacy_response_items_inquiry_idx
  on public.pharmacy_response_items (inquiry_id, inquiry_item_id);

alter table public.pharmacies enable row level security;
alter table public.pharmacy_members enable row level security;
alter table public.inquiries enable row level security;
alter table public.inquiry_items enable row level security;
alter table public.inquiry_targets enable row level security;
alter table public.pharmacy_responses enable row level security;
alter table public.pharmacy_response_items enable row level security;

revoke all on table public.pharmacies from anon, authenticated;
revoke all on table public.pharmacy_members from anon, authenticated;
revoke all on table public.inquiries from anon, authenticated;
revoke all on table public.inquiry_items from anon, authenticated;
revoke all on table public.inquiry_targets from anon, authenticated;
revoke all on table public.pharmacy_responses from anon, authenticated;
revoke all on table public.pharmacy_response_items from anon, authenticated;

grant select on table public.pharmacies to anon, authenticated;
grant select on table public.pharmacy_members to authenticated;
grant select on table public.inquiries to authenticated;
grant select on table public.inquiry_items to authenticated;
grant select on table public.inquiry_targets to authenticated;
grant select on table public.pharmacy_responses to authenticated;
grant select on table public.pharmacy_response_items to authenticated;

create policy pharmacies_select_participating
  on public.pharmacies
  for select
  to anon, authenticated
  using (
    is_participating
    and verified_at is not null
    and discontinued_at is null
  );

create policy pharmacy_members_select_own
  on public.pharmacy_members
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create or replace function private.is_active_pharmacy_member(target_pharmacy_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    (select auth.uid()) is not null
    and exists (
      select 1
      from public.pharmacy_members
      where pharmacy_id = target_pharmacy_id
        and user_id = (select auth.uid())
        and membership_status = 'active'
        and revoked_at is null
    );
$$;

create or replace function private.can_read_inquiry(target_inquiry_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    (select auth.uid()) is not null
    and (
      exists (
        select 1
        from public.inquiries
        where id = target_inquiry_id
          and user_id = (select auth.uid())
      )
      or exists (
        select 1
        from public.inquiry_targets target
        join public.pharmacy_members member
          on member.pharmacy_id = target.pharmacy_id
        where target.inquiry_id = target_inquiry_id
          and member.user_id = (select auth.uid())
          and member.membership_status = 'active'
          and member.revoked_at is null
      )
    );
$$;

revoke all on schema private from public, anon;
grant usage on schema private to authenticated;
revoke execute on function private.is_active_pharmacy_member(uuid)
  from public, anon, authenticated;
revoke execute on function private.can_read_inquiry(uuid)
  from public, anon, authenticated;

create policy inquiries_select_authorized
  on public.inquiries
  for select
  to authenticated
  using ((select private.can_read_inquiry(id)));

create policy inquiry_items_select_authorized
  on public.inquiry_items
  for select
  to authenticated
  using ((select private.can_read_inquiry(inquiry_id)));

create policy inquiry_targets_select_authorized
  on public.inquiry_targets
  for select
  to authenticated
  using ((select private.can_read_inquiry(inquiry_id)));

create policy pharmacy_responses_select_authorized
  on public.pharmacy_responses
  for select
  to authenticated
  using ((select private.can_read_inquiry(inquiry_id)));

create policy pharmacy_response_items_select_authorized
  on public.pharmacy_response_items
  for select
  to authenticated
  using ((select private.can_read_inquiry(inquiry_id)));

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
  from public.pharmacies
  where is_participating
    and verified_at is not null
    and discontinued_at is null
    and extensions.st_dwithin(location, request_point, requested_radius_meters);

  return pharmacy_count;
end;
$$;

comment on function public.count_nearby_participating_pharmacies(double precision, double precision, integer) is
  '정확한 사용자 좌표를 저장하지 않고 요청 시점의 참여 약국 수만 계산한다.';

revoke execute on function public.count_nearby_participating_pharmacies(
  double precision,
  double precision,
  integer
) from public;
grant execute on function public.count_nearby_participating_pharmacies(
  double precision,
  double precision,
  integer
) to anon, authenticated;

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
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;

  if not exists (
    select 1
    from public.profiles
    where id = caller_id
      and deleted_at is null
  ) then
    raise exception 'active_profile_required' using errcode = '42501';
  end if;

  if (
    select count(distinct document_type)
    from public.user_agreements
    where user_id = caller_id
      and document_type in ('service_terms', 'privacy_policy')
      and withdrawn_at is null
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
      or coalesce(char_length(btrim(item ->> 'displayName')), 0) not between 1 and 200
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
    (item_order - 1)::smallint,
    btrim(item ->> 'displayName'),
    nullif(btrim(item ->> 'productCode'), ''),
    nullif(btrim(item ->> 'ingredientCode'), ''),
    nullif(btrim(item ->> 'dosageForm'), ''),
    nullif(btrim(item ->> 'strength'), '')
  from jsonb_array_elements(medicine_items) with ordinality as entry(item, item_order);

  insert into public.inquiry_targets (
    inquiry_id,
    pharmacy_id,
    distance_meters
  )
  select
    created_inquiry.id,
    id,
    round(extensions.st_distance(location, request_point))::integer
  from public.pharmacies
  where is_participating
    and verified_at is not null
    and discontinued_at is null
    and extensions.st_dwithin(location, request_point, requested_radius_meters)
  order by extensions.st_distance(location, request_point), id;

  get diagnostics target_count = row_count;

  if target_count = 0 then
    raise exception 'no_participating_pharmacy' using errcode = 'P0001';
  end if;

  return created_inquiry;
end;
$$;

comment on function public.create_pharmacy_inquiry(jsonb, integer, double precision, double precision) is
  '인증·필수 동의를 확인하고 정확한 좌표를 저장하지 않은 채 반경 내 참여 약국에 문의를 생성한다.';

revoke execute on function public.create_pharmacy_inquiry(
  jsonb,
  integer,
  double precision,
  double precision
) from public, anon;
grant execute on function public.create_pharmacy_inquiry(
  jsonb,
  integer,
  double precision,
  double precision
) to authenticated;

create or replace function public.submit_pharmacy_response(
  target_inquiry_id uuid,
  target_pharmacy_id uuid,
  response_status text,
  response_items jsonb
)
returns public.pharmacy_responses
language plpgsql
security definer
set search_path = ''
as $$
declare
  saved_response public.pharmacy_responses;
  expected_item_count integer;
begin
  if (select auth.uid()) is null
    or not private.is_active_pharmacy_member(target_pharmacy_id) then
    raise exception 'active_pharmacy_membership_required' using errcode = '42501';
  end if;

  if response_status not in (
    'all_available',
    'partial',
    'consultation_possible',
    'unavailable',
    'checking'
  ) then
    raise exception 'invalid_response_status' using errcode = '22023';
  end if;

  if not exists (
    select 1
    from public.inquiry_targets target
    join public.inquiries inquiry on inquiry.id = target.inquiry_id
    where target.inquiry_id = target_inquiry_id
      and target.pharmacy_id = target_pharmacy_id
      and inquiry.status = 'open'
      and inquiry.expires_at > now()
  ) then
    raise exception 'inquiry_not_open_for_pharmacy' using errcode = '42501';
  end if;

  select count(*)
  into expected_item_count
  from public.inquiry_items
  where inquiry_id = target_inquiry_id;

  if response_items is null
    or jsonb_typeof(response_items) <> 'array'
    or jsonb_array_length(response_items) <> expected_item_count then
    raise exception 'response_must_cover_every_inquiry_item' using errcode = '22023';
  end if;

  if exists (
    select 1
    from jsonb_array_elements(response_items) item
    where jsonb_typeof(item) <> 'object'
      or coalesce(item ->> 'status', '') not in (
        'available',
        'consultation_possible',
        'unavailable',
        'checking'
      )
      or coalesce(char_length(nullif(btrim(item ->> 'consultationCandidateProductCode'), '')), 0) > 40
      or coalesce(char_length(nullif(btrim(item ->> 'consultationCandidateDisplayName'), '')), 0) > 200
      or (
        item ->> 'status' <> 'consultation_possible'
        and (
          nullif(btrim(item ->> 'consultationCandidateProductCode'), '') is not null
          or nullif(btrim(item ->> 'consultationCandidateDisplayName'), '') is not null
        )
      )
  ) then
    raise exception 'invalid_response_item' using errcode = '22023';
  end if;

  if exists (
    select 1
    from jsonb_array_elements(response_items) item
    cross join lateral jsonb_object_keys(item) item_key
    where item_key not in (
      'inquiryItemId',
      'status',
      'consultationCandidateProductCode',
      'consultationCandidateDisplayName'
    )
  ) then
    raise exception 'unknown_response_item_field' using errcode = '22023';
  end if;

  if response_status = 'all_available' and exists (
    select 1
    from jsonb_array_elements(response_items) item
    where item ->> 'status' <> 'available'
  ) then
    raise exception 'all_available_requires_every_item_available' using errcode = '22023';
  end if;

  if response_status = 'unavailable' and exists (
    select 1
    from jsonb_array_elements(response_items) item
    where item ->> 'status' <> 'unavailable'
  ) then
    raise exception 'unavailable_requires_every_item_unavailable' using errcode = '22023';
  end if;

  if response_status = 'consultation_possible' and not exists (
    select 1
    from jsonb_array_elements(response_items) item
    where item ->> 'status' = 'consultation_possible'
  ) then
    raise exception 'consultation_response_requires_candidate_item' using errcode = '22023';
  end if;

  if response_status = 'checking' and not exists (
    select 1
    from jsonb_array_elements(response_items) item
    where item ->> 'status' = 'checking'
  ) then
    raise exception 'checking_response_requires_checking_item' using errcode = '22023';
  end if;

  if response_status = 'partial' and not (
    exists (
      select 1
      from jsonb_array_elements(response_items) item
      where item ->> 'status' in ('available', 'consultation_possible')
    )
    and exists (
      select 1
      from jsonb_array_elements(response_items) item
      where item ->> 'status' in ('unavailable', 'checking')
    )
  ) then
    raise exception 'partial_response_requires_mixed_item_states' using errcode = '22023';
  end if;

  if (
    select count(distinct (item ->> 'inquiryItemId')::bigint)
    from jsonb_array_elements(response_items) item
    join public.inquiry_items inquiry_item
      on inquiry_item.id = (item ->> 'inquiryItemId')::bigint
      and inquiry_item.inquiry_id = target_inquiry_id
  ) <> expected_item_count then
    raise exception 'response_items_do_not_match_inquiry' using errcode = '22023';
  end if;

  insert into public.pharmacy_responses (
    inquiry_id,
    pharmacy_id,
    status,
    responded_at,
    expires_at,
    updated_at
  )
  values (
    target_inquiry_id,
    target_pharmacy_id,
    response_status,
    now(),
    now() + interval '10 minutes',
    now()
  )
  on conflict (inquiry_id, pharmacy_id)
  do update set
    status = excluded.status,
    responded_at = now(),
    expires_at = now() + interval '10 minutes',
    updated_at = now()
  returning * into saved_response;

  delete from public.pharmacy_response_items
  where response_id = saved_response.id;

  insert into public.pharmacy_response_items (
    response_id,
    inquiry_id,
    inquiry_item_id,
    status,
    consultation_candidate_product_code,
    consultation_candidate_display_name
  )
  select
    saved_response.id,
    target_inquiry_id,
    (item ->> 'inquiryItemId')::bigint,
    item ->> 'status',
    nullif(btrim(item ->> 'consultationCandidateProductCode'), ''),
    nullif(btrim(item ->> 'consultationCandidateDisplayName'), '')
  from jsonb_array_elements(response_items) item;

  return saved_response;
exception
  when invalid_text_representation then
    raise exception 'invalid_inquiry_item_id' using errcode = '22023';
end;
$$;

comment on function public.submit_pharmacy_response(uuid, uuid, text, jsonb) is
  '대상 약국의 활성 구성원만 모든 문의 약품에 대한 수동 응답을 원자적으로 제출한다.';

revoke execute on function public.submit_pharmacy_response(uuid, uuid, text, jsonb)
  from public, anon;
grant execute on function public.submit_pharmacy_response(uuid, uuid, text, jsonb)
  to authenticated;

create or replace function public.cancel_own_inquiry(target_inquiry_id uuid)
returns public.inquiries
language plpgsql
security definer
set search_path = ''
as $$
declare
  cancelled_inquiry public.inquiries;
begin
  if (select auth.uid()) is null then
    raise exception 'authentication_required' using errcode = '28000';
  end if;

  update public.inquiries
  set status = 'cancelled', closed_at = now()
  where id = target_inquiry_id
    and user_id = (select auth.uid())
    and status = 'open'
  returning * into cancelled_inquiry;

  if cancelled_inquiry.id is null then
    raise exception 'open_owned_inquiry_not_found' using errcode = 'P0002';
  end if;

  return cancelled_inquiry;
end;
$$;

revoke execute on function public.cancel_own_inquiry(uuid) from public, anon;
grant execute on function public.cancel_own_inquiry(uuid) to authenticated;

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'inquiries'
  ) then
    alter publication supabase_realtime add table public.inquiries;
  end if;

  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'pharmacy_responses'
  ) then
    alter publication supabase_realtime add table public.pharmacy_responses;
  end if;
end;
$$;
