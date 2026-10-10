-- Virtual project pharmacies use real inquiry persistence, never licence approval.
create table yakri_private.project_pharmacy_links (
 claim_id uuid primary key references public.pharmacy_claim_requests(id) on delete cascade,
 pharmacy_id uuid unique not null references public.pharmacies(id),
 connected_by uuid not null references auth.users(id), connected_at timestamptz not null default now()
);
create table yakri_private.project_pharmacy_members (
 pharmacy_id uuid not null references public.pharmacies(id),
 user_id uuid not null references auth.users(id) on delete cascade,
 can_send boolean not null default false, can_receive boolean not null default false,
 primary key(pharmacy_id,user_id)
);
alter table yakri_private.project_pharmacy_links enable row level security;
alter table yakri_private.project_pharmacy_members enable row level security;
revoke all on yakri_private.project_pharmacy_links,yakri_private.project_pharmacy_members from public,anon,authenticated;

create function public.admin_connect_project_pharmacy(target_claim uuid) returns uuid language plpgsql security definer set search_path='' as $$
declare c public.pharmacy_claim_requests; pid uuid;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 select * into c from public.pharmacy_claim_requests where id=target_claim for update;
 if c.id is null then raise exception 'claim_missing' using errcode='22023';end if;
 select pharmacy_id into pid from yakri_private.project_pharmacy_links where claim_id=c.id;
 if pid is null then
  insert into public.pharmacies(source_pharmacy_id,display_name,address,location,data_source,data_source_version,is_participating,is_demo_participating)
  values('yakri-project-'||c.id,c.pharmacy_name,'프로젝트 가상 약국 · 실제 위치 없음',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'yakri_project_test','2026-10-09',false,false) returning id into pid;
  insert into yakri_private.project_pharmacy_links(claim_id,pharmacy_id,connected_by) values(c.id,pid,auth.uid());
 end if;
 insert into yakri_private.project_pharmacy_members(pharmacy_id,user_id,can_send) values(pid,c.user_id,true)
 on conflict(pharmacy_id,user_id) do update set can_send=true;
 insert into yakri_private.project_pharmacy_members(pharmacy_id,user_id,can_receive)
 select pid,user_id,true from public.demo_pharmacy_operators where revoked_at is null
 on conflict(pharmacy_id,user_id) do update set can_receive=true;
 return pid;
end; $$;
create function public.admin_project_claims() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 return (select coalesce(jsonb_agg(to_jsonb(q)),'[]') from (select c.id,c.pharmacy_name,c.created_at,l.pharmacy_id from public.pharmacy_claim_requests c left join yakri_private.project_pharmacy_links l on l.claim_id=c.id order by c.created_at desc limit 100) q);
end; $$;
create function public.list_project_pharmacies() returns table(pharmacy_id uuid,display_name text) language sql stable security definer set search_path='' as $$
 select p.id,p.display_name from yakri_private.project_pharmacy_members m join public.pharmacies p on p.id=m.pharmacy_id join public.profiles u on u.id=m.user_id
 where m.user_id=auth.uid() and m.can_send and u.deleted_at is null and p.discontinued_at is null order by p.display_name,p.id
$$;
create function public.create_project_inquiry(medicine_items jsonb,selected_pharmacy_id uuid) returns public.demo_inquiries language plpgsql security definer set search_path='' as $$
declare caller uuid:=auth.uid(); result public.demo_inquiries; pname text;
begin
 if caller is null then raise exception 'authentication_required' using errcode='28000';end if;
 -- Serialize the per-account rate limit and verify active profile.
 perform 1 from public.profiles where id=caller and deleted_at is null for update;
 if not found then raise exception 'active_profile_required' using errcode='42501';end if;
 if not exists(select 1 from public.user_agreements where user_id=caller and document_type='service_terms' and document_version='2026-09-17' and withdrawn_at is null)
 or not exists(select 1 from public.user_agreements where user_id=caller and document_type='privacy_policy' and document_version='2026-09-25' and withdrawn_at is null) then raise exception 'required_agreements_missing' using errcode='42501';end if;
 select p.display_name into pname from public.pharmacies p join yakri_private.project_pharmacy_members m on m.pharmacy_id=p.id where p.id=selected_pharmacy_id and p.data_source='yakri_project_test' and p.discontinued_at is null and m.user_id=caller and m.can_send;
 if pname is null then raise exception 'project_pharmacy_access_required' using errcode='42501';end if;
 if medicine_items is null or jsonb_typeof(medicine_items)<>'array' then raise exception 'invalid_medicine_items' using errcode='22023';end if;
 if jsonb_array_length(medicine_items) not between 1 and 20 then raise exception 'invalid_medicine_items' using errcode='22023';end if;
 if exists(select 1 from jsonb_array_elements(medicine_items) i where jsonb_typeof(i)<>'object') then raise exception 'invalid_medicine_item' using errcode='22023';end if;
 if exists(select 1 from jsonb_array_elements(medicine_items) i cross join lateral jsonb_each(i) f where f.key not in ('displayName','productCode','ingredientCode','dosageForm','strength') or jsonb_typeof(f.value)<>'string') then raise exception 'invalid_medicine_item' using errcode='22023';end if;
 if (select count(*) from public.demo_inquiries where patient_id=caller and created_at>now()-interval '1 hour')>=30 then raise exception 'demo_rate_limit' using errcode='54000';end if;
 -- Existing medicine-code/name validation and operations pause triggers also apply.
 insert into public.demo_inquiries(patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters) values(caller,selected_pharmacy_id,pname,medicine_items,1000) returning * into result;
 return result;
end; $$;
create or replace function public.can_handle_pharmacy(target uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.profiles where id=auth.uid() and deleted_at is null) and exists(
 select 1 from public.pharmacies p where p.id=target and p.discontinued_at is null and
 case when p.data_source='yakri_project_test' then
 exists(select 1 from yakri_private.project_pharmacy_members m join public.demo_pharmacy_operators o on o.user_id=m.user_id where m.pharmacy_id=p.id and m.user_id=auth.uid() and m.can_receive and o.revoked_at is null)
 else exists(select 1 from public.demo_pharmacy_operators o where o.user_id=auth.uid() and o.revoked_at is null)
 or exists(select 1 from yakri_private.pharmacist_access a where a.user_id=auth.uid() and a.pharmacy_id=p.id and a.revoked_at is null) end)
$$;
create or replace function public.list_demo_operator_pharmacies() returns table(pharmacy_id uuid,display_name text,pending_count bigint) language plpgsql stable security definer set search_path='' as $$
begin
 perform public.require_demo_operator();
 return query select p.id,p.display_name,count(i.id) filter(where i.status in ('queued','received') and i.expires_at>now())
 from public.pharmacies p left join public.demo_inquiries i on i.pharmacy_id=p.id and i.status<>'cancelled'
 where public.can_handle_pharmacy(p.id) and (p.data_source='yakri_project_test' or i.id is not null)
 group by p.id,p.display_name order by max(i.created_at) desc nulls last,p.display_name limit 100;
end; $$;
revoke all on function public.admin_connect_project_pharmacy(uuid),public.admin_project_claims(),public.list_project_pharmacies(),public.create_project_inquiry(jsonb,uuid) from public,anon,authenticated;
grant execute on function public.admin_connect_project_pharmacy(uuid),public.admin_project_claims(),public.list_project_pharmacies(),public.create_project_inquiry(jsonb,uuid) to authenticated;
