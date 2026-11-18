-- A request key binds one patient to one request without storing location.
create table yakri_private.demo_inquiry_request_keys (
  owner_id uuid not null references auth.users(id) on delete cascade,
  request_id uuid not null,
  payload_hash bytea not null,
  inquiry_id uuid references public.demo_inquiries(id) on delete set null,
  created_at timestamptz not null default now(),
  primary key(owner_id, request_id)
);
alter table yakri_private.demo_inquiry_request_keys enable row level security;
revoke all on yakri_private.demo_inquiry_request_keys from public, anon, authenticated;

create function public.create_demo_inquiry_v2(
  medicine_items jsonb, selected_pharmacy_id uuid,
  requested_latitude double precision, requested_longitude double precision,
  requested_radius_meters integer, request_id uuid, request_token uuid, expected_owner uuid
) returns public.demo_inquiries
language plpgsql security definer set search_path = '' as $$
declare
  caller uuid := auth.uid();
  previous yakri_private.demo_inquiry_request_keys%rowtype;
  result public.demo_inquiries%rowtype;
  document text;
begin
  if caller is null or request_id is null or request_token is null or expected_owner is null or expected_owner <> caller then
    raise exception 'authentication_and_request_id_required' using errcode='28000';
  end if;
  if medicine_items is null or jsonb_typeof(medicine_items) <> 'array'
    or jsonb_array_length(medicine_items) not between 1 and 20
    or octet_length(medicine_items::text) > 20000 then
    raise exception 'invalid_medicine_items' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(caller::text || ':' || request_id::text, 0));
  if not exists (select 1 from auth.users u join auth.sessions s on s.user_id=u.id
      where u.id=caller and u.email_confirmed_at is not null
      and s.id::text=auth.jwt()->>'session_id'
      and (s.not_after is null or s.not_after > now())) then
    raise exception 'active_session_required' using errcode='42501';
  end if;
  if not exists(select 1 from public.profiles where id=caller and deleted_at is null)
    or not exists(select 1 from public.user_agreements where user_id=caller and document_type='service_terms' and document_version='2026-09-17' and withdrawn_at is null)
    or not exists(select 1 from public.user_agreements where user_id=caller and document_type='privacy_policy' and document_version='2026-09-25' and withdrawn_at is null) then
    raise exception 'active_profile_and_agreements_required' using errcode='42501';
  end if;
  -- Location is used for initial eligibility only, never retained in request metadata.
  document := jsonb_build_array('demo', medicine_items, selected_pharmacy_id, requested_radius_meters)::text;
  select * into previous from yakri_private.demo_inquiry_request_keys k
    where k.owner_id=caller and k.request_id=create_demo_inquiry_v2.request_id;
  if found then
    if previous.payload_hash <> extensions.hmac(convert_to(document,'UTF8'), convert_to(request_token::text,'UTF8'), 'sha256') then
      raise exception 'idempotency_mismatch' using errcode='23505';
    end if;
    select * into result from public.demo_inquiries d
      where d.id=previous.inquiry_id and d.patient_id=caller;
    if result.id is null then raise exception 'original_inquiry_unavailable' using errcode='42501'; end if;
    return result;
  end if;
  result := public.create_demo_inquiry(medicine_items, selected_pharmacy_id,
                                      requested_latitude, requested_longitude, requested_radius_meters);
  insert into yakri_private.demo_inquiry_request_keys(owner_id,request_id,payload_hash,inquiry_id)
    values(caller,request_id,extensions.hmac(convert_to(document,'UTF8'),convert_to(request_token::text,'UTF8'),'sha256'),result.id);
  return result;
end; $$;
revoke all on function public.create_demo_inquiry_v2(jsonb,uuid,double precision,double precision,integer,uuid,uuid,uuid) from public,anon,authenticated;
grant execute on function public.create_demo_inquiry_v2(jsonb,uuid,double precision,double precision,integer,uuid,uuid,uuid) to authenticated;

create function public.create_project_inquiry_v2(
  medicine_items jsonb, selected_pharmacy_id uuid,
  request_id uuid, request_token uuid, expected_owner uuid
) returns public.demo_inquiries
language plpgsql security definer set search_path = '' as $$
declare
  caller uuid := auth.uid();
  previous yakri_private.demo_inquiry_request_keys%rowtype;
  result public.demo_inquiries%rowtype;
  document text;
begin
  if caller is null or request_id is null or request_token is null or expected_owner is null or expected_owner <> caller then
    raise exception 'authentication_and_request_id_required' using errcode='28000';
  end if;
  if medicine_items is null or jsonb_typeof(medicine_items) <> 'array'
    or jsonb_array_length(medicine_items) not between 1 and 20
    or octet_length(medicine_items::text) > 20000 then
    raise exception 'invalid_medicine_items' using errcode='22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(caller::text || ':' || request_id::text, 0));
  if not exists (select 1 from auth.users u join auth.sessions s on s.user_id=u.id
      where u.id=caller and u.email_confirmed_at is not null
      and s.id::text=auth.jwt()->>'session_id'
      and (s.not_after is null or s.not_after > now())) then
    raise exception 'active_session_required' using errcode='42501';
  end if;
  if not exists(select 1 from public.profiles where id=caller and deleted_at is null)
    or not exists(select 1 from public.user_agreements where user_id=caller and document_type='service_terms' and document_version='2026-09-17' and withdrawn_at is null)
    or not exists(select 1 from public.user_agreements where user_id=caller and document_type='privacy_policy' and document_version='2026-09-25' and withdrawn_at is null) then
    raise exception 'active_profile_and_agreements_required' using errcode='42501';
  end if;
  if not exists (
    select 1 from public.pharmacies p
    join yakri_private.project_pharmacy_members m on m.pharmacy_id=p.id
    join yakri_private.project_pharmacy_links l on l.pharmacy_id=p.id
    where p.id=selected_pharmacy_id and p.data_source='yakri_project_test'
      and p.discontinued_at is null and l.review_status='approved'
      and m.user_id=caller and m.can_send
  ) then raise exception 'project_pharmacy_access_required' using errcode='42501'; end if;
  document := jsonb_build_array('project', medicine_items, selected_pharmacy_id)::text;
  select * into previous from yakri_private.demo_inquiry_request_keys k
    where k.owner_id=caller and k.request_id=create_project_inquiry_v2.request_id;
  if found then
    if previous.payload_hash <> extensions.hmac(convert_to(document,'UTF8'), convert_to(request_token::text,'UTF8'), 'sha256') then
      raise exception 'idempotency_mismatch' using errcode='23505';
    end if;
    select * into result from public.demo_inquiries d
      where d.id=previous.inquiry_id and d.patient_id=caller;
    if result.id is null then raise exception 'original_inquiry_unavailable' using errcode='42501'; end if;
    return result;
  end if;
  result := public.create_project_inquiry(medicine_items, selected_pharmacy_id);
  insert into yakri_private.demo_inquiry_request_keys(owner_id,request_id,payload_hash,inquiry_id)
    values(caller,request_id,extensions.hmac(convert_to(document,'UTF8'),convert_to(request_token::text,'UTF8'),'sha256'),result.id);
  return result;
end; $$;
revoke all on function public.create_project_inquiry_v2(jsonb,uuid,uuid,uuid,uuid) from public,anon,authenticated;
grant execute on function public.create_project_inquiry_v2(jsonb,uuid,uuid,uuid,uuid) to authenticated;
