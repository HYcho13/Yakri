-- Graduation demonstration only. Actual membership/verification is untouched.
alter table public.pharmacies add column is_demo_participating boolean not null default true;
create table public.demo_inquiries (
 id uuid primary key default gen_random_uuid(),
 patient_id uuid not null references auth.users(id) on delete cascade,
 pharmacy_id uuid not null references public.pharmacies(id),
 pharmacy_name text not null,
 medicine_items jsonb not null check (jsonb_typeof(medicine_items) = 'array'),
 radius_meters integer not null check (radius_meters between 500 and 5000),
 status text not null default 'queued' check (status in ('queued','received','cancelled')),
 created_at timestamptz not null default now(),
 expires_at timestamptz not null default now() + interval '30 minutes',
 received_at timestamptz
);
create index demo_inquiries_owner_created_idx on public.demo_inquiries(patient_id, created_at desc);
create index demo_inquiries_pharmacy_idx on public.demo_inquiries(pharmacy_id);
alter table public.demo_inquiries enable row level security;
create policy demo_inquiries_read_own on public.demo_inquiries for select to authenticated using (patient_id = (select auth.uid()));
revoke all on public.demo_inquiries from anon, authenticated;
grant select on public.demo_inquiries to authenticated;

create function public.demo_request_point(requested_latitude double precision, requested_longitude double precision, requested_radius_meters integer)
returns extensions.geography language plpgsql immutable set search_path = '' as $$
begin
 if requested_latitude is null or not (requested_latitude between -90 and 90)
 or requested_longitude is null or not (requested_longitude between -180 and 180)
 or requested_radius_meters is null or not (requested_radius_meters between 500 and 5000) then
 raise exception 'invalid_demo_location_or_radius' using errcode='22023'; end if;
 return extensions.st_setsrid(extensions.st_makepoint(requested_longitude, requested_latitude),4326)::extensions.geography;
end; $$;
revoke all on function public.demo_request_point(double precision,double precision,integer) from public,anon,authenticated;

create function public.list_demo_pharmacies(requested_latitude double precision, requested_longitude double precision, requested_radius_meters integer)
returns table(pharmacy_id uuid, display_name text, address text, phone_number text, distance_meters integer, latitude double precision, longitude double precision)
language plpgsql stable security definer set search_path = '' as $$
declare pt extensions.geography := public.demo_request_point(requested_latitude,requested_longitude,requested_radius_meters);
begin
 return query select p.id,p.display_name,p.address,p.phone_number,round(extensions.st_distance(p.location,pt))::integer,
 extensions.st_y(p.location::extensions.geometry),extensions.st_x(p.location::extensions.geometry)
 from public.pharmacies p where p.is_demo_participating and p.discontinued_at is null and extensions.st_dwithin(p.location,pt,requested_radius_meters)
 order by extensions.st_distance(p.location,pt),p.display_name,p.id limit 50;
end; $$;
create function public.count_demo_pharmacies(requested_latitude double precision, requested_longitude double precision, requested_radius_meters integer)
returns bigint language plpgsql stable security definer set search_path = '' as $$
declare pt extensions.geography := public.demo_request_point(requested_latitude,requested_longitude,requested_radius_meters);
begin return (select count(*) from public.pharmacies p where p.is_demo_participating and p.discontinued_at is null and extensions.st_dwithin(p.location,pt,requested_radius_meters)); end; $$;

create function public.create_demo_inquiry(medicine_items jsonb, selected_pharmacy_id uuid, requested_latitude double precision, requested_longitude double precision, requested_radius_meters integer)
returns public.demo_inquiries language plpgsql security definer set search_path = '' as $$
declare caller uuid := (select auth.uid()); pt extensions.geography; selected_name text; result public.demo_inquiries;
begin
 if caller is null then raise exception 'authentication_required' using errcode='28000'; end if;
 if not exists(select 1 from public.profiles where id=caller and deleted_at is null) then raise exception 'active_profile_required' using errcode='42501'; end if;
 if not exists(select 1 from public.user_agreements where user_id=caller and document_type='service_terms' and document_version='2026-09-17' and withdrawn_at is null)
 or not exists(select 1 from public.user_agreements where user_id=caller and document_type='privacy_policy' and document_version='2026-09-25' and withdrawn_at is null) then raise exception 'required_agreements_missing' using errcode='42501'; end if;
 if medicine_items is null or jsonb_typeof(medicine_items)<>'array' then raise exception 'invalid_medicine_items' using errcode='22023'; end if;
 if jsonb_array_length(medicine_items) not between 1 and 20 then raise exception 'invalid_medicine_items' using errcode='22023'; end if;
 if exists(select 1 from jsonb_array_elements(medicine_items) i where jsonb_typeof(i)<>'object') then raise exception 'invalid_medicine_item' using errcode='22023'; end if;
 if exists(select 1 from jsonb_array_elements(medicine_items) i where jsonb_typeof(i->'displayName') is distinct from 'string' or coalesce(length(btrim(i->>'displayName')),0) not between 1 and 500)
 or exists(select 1 from jsonb_array_elements(medicine_items) i cross join lateral jsonb_each(i) f where f.key not in ('displayName','productCode','ingredientCode','dosageForm','strength') or jsonb_typeof(f.value)<>'string' or (f.key<>'displayName' and length(f.value #>> '{}') > case when f.key in ('productCode','ingredientCode') then 40 else 120 end)) then raise exception 'invalid_medicine_item' using errcode='22023'; end if;
 pt := public.demo_request_point(requested_latitude,requested_longitude,requested_radius_meters);
 select p.display_name into selected_name from public.pharmacies p where p.id=selected_pharmacy_id and p.is_demo_participating and p.discontinued_at is null and extensions.st_dwithin(p.location,pt,requested_radius_meters);
 if selected_name is null then raise exception 'demo_pharmacy_not_in_radius' using errcode='22023'; end if;
 if (select count(*) from public.demo_inquiries where patient_id=caller and created_at>now()-interval '1 hour') >= 30 then raise exception 'demo_rate_limit' using errcode='54000'; end if;
 insert into public.demo_inquiries(patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters) values(caller,selected_pharmacy_id,selected_name,medicine_items,requested_radius_meters) returning * into result;
 return result;
end; $$;
create function public.receive_demo_inquiry(target_inquiry_id uuid)
returns public.demo_inquiries language plpgsql security definer set search_path = '' as $$
declare result public.demo_inquiries;
begin
 update public.demo_inquiries set status='received',received_at=coalesce(received_at,now()) where id=target_inquiry_id and patient_id=(select auth.uid()) and status in ('queued','received') and expires_at>now() returning * into result;
 if result.id is null then raise exception 'demo_inquiry_unavailable' using errcode='42501'; end if; return result;
end; $$;
create function public.cancel_demo_inquiry(target_inquiry_id uuid)
returns public.demo_inquiries language plpgsql security definer set search_path = '' as $$
declare result public.demo_inquiries;
begin
 update public.demo_inquiries set status='cancelled' where id=target_inquiry_id and patient_id=(select auth.uid()) and status in ('queued','cancelled') and expires_at>now() returning * into result;
 if result.id is null then raise exception 'demo_inquiry_unavailable' using errcode='42501'; end if; return result;
end; $$;
revoke all on function public.list_demo_pharmacies(double precision,double precision,integer),public.count_demo_pharmacies(double precision,double precision,integer),public.create_demo_inquiry(jsonb,uuid,double precision,double precision,integer),public.receive_demo_inquiry(uuid),public.cancel_demo_inquiry(uuid) from public,anon,authenticated;
grant execute on function public.list_demo_pharmacies(double precision,double precision,integer),public.count_demo_pharmacies(double precision,double precision,integer) to anon,authenticated;
grant execute on function public.create_demo_inquiry(jsonb,uuid,double precision,double precision,integer),public.receive_demo_inquiry(uuid),public.cancel_demo_inquiry(uuid) to authenticated;
comment on table public.demo_inquiries is 'Graduation demo only: no actual pharmacy delivery, inventory response or medicine order. Owner-only shared-account receiver.';
