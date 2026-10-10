-- Project pharmacy membership is provisioned only by explicit administrator approval.
-- Preserve real licensing/legacy claim status independently.
alter table yakri_private.project_pharmacy_links add column review_status text not null default 'pending' check(review_status in ('pending','approved','revoked')),
 add column approved_by uuid references auth.users(id), add column approved_at timestamptz;
-- The original connector is now an internal helper, inaccessible through the Data API.
revoke all on function public.admin_connect_project_pharmacy(uuid) from public,anon,authenticated;
create function public.admin_approve_project_pharmacy(target_claim uuid,confirm_project_review boolean) returns uuid language plpgsql security definer set search_path='' as $$
declare pid uuid;
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 if confirm_project_review is distinct from true then raise exception 'project_review_confirmation_required' using errcode='22023';end if;
 pid:=public.admin_connect_project_pharmacy(target_claim);
 update yakri_private.project_pharmacy_links set review_status='approved',approved_by=auth.uid(),approved_at=now() where claim_id=target_claim;
 update public.pharmacies set discontinued_at=null where id=pid and data_source='yakri_project_test';
 return pid;
end; $$;
revoke all on function public.admin_approve_project_pharmacy(uuid,boolean) from public,anon,authenticated;
grant execute on function public.admin_approve_project_pharmacy(uuid,boolean) to authenticated;
create or replace function public.admin_project_claims() returns jsonb language plpgsql stable security definer set search_path='' as $$
begin
 if not public.is_review_admin() then raise exception 'admin_required' using errcode='42501';end if;
 return (select coalesce(jsonb_agg(to_jsonb(q)),'[]') from (
 select c.id,c.pharmacy_name,c.created_at,c.address,c.note,c.status as claim_status,
 case when l.review_status='approved' and p.discontinued_at is null then l.pharmacy_id else null end as pharmacy_id,
 coalesce(l.review_status,'pending') as project_status,l.approved_at
 from public.pharmacy_claim_requests c left join yakri_private.project_pharmacy_links l on l.claim_id=c.id left join public.pharmacies p on p.id=l.pharmacy_id order by c.created_at desc limit 100) q);
end; $$;
create or replace function public.list_project_pharmacies() returns table(pharmacy_id uuid,display_name text) language sql stable security definer set search_path='' as $$
 select p.id,p.display_name from yakri_private.project_pharmacy_members m join public.pharmacies p on p.id=m.pharmacy_id join public.profiles u on u.id=m.user_id join yakri_private.project_pharmacy_links l on l.pharmacy_id=p.id
 where m.user_id=auth.uid() and m.can_send and u.deleted_at is null and p.discontinued_at is null and l.review_status='approved' order by p.display_name,p.id
$$;
-- Pending or revoked project sites remain hidden even if an obsolete membership exists.
create or replace function public.can_handle_pharmacy(target uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.profiles where id=auth.uid() and deleted_at is null) and exists(
 select 1 from public.pharmacies p where p.id=target and p.discontinued_at is null and
 case when p.data_source='yakri_project_test' then
 exists(select 1 from yakri_private.project_pharmacy_members m join public.demo_pharmacy_operators o on o.user_id=m.user_id join yakri_private.project_pharmacy_links l on l.pharmacy_id=m.pharmacy_id where m.pharmacy_id=p.id and m.user_id=auth.uid() and m.can_receive and o.revoked_at is null and l.review_status='approved')
 else exists(select 1 from public.demo_pharmacy_operators o where o.user_id=auth.uid() and o.revoked_at is null)
 or exists(select 1 from yakri_private.pharmacist_access a where a.user_id=auth.uid() and a.pharmacy_id=p.id and a.revoked_at is null) end)
$$;

create or replace function public.create_project_inquiry(medicine_items jsonb,selected_pharmacy_id uuid) returns public.demo_inquiries language plpgsql security definer set search_path='' as $$
declare caller uuid:=auth.uid(); result public.demo_inquiries; pname text;
begin
 if caller is null then raise exception 'authentication_required' using errcode='28000';end if;
 -- Serialize the per-account rate limit and verify active profile.
 perform 1 from public.profiles where id=caller and deleted_at is null for update;
 if not found then raise exception 'active_profile_required' using errcode='42501';end if;
 if not exists(select 1 from public.user_agreements where user_id=caller and document_type='service_terms' and document_version='2026-09-17' and withdrawn_at is null)
 or not exists(select 1 from public.user_agreements where user_id=caller and document_type='privacy_policy' and document_version='2026-09-25' and withdrawn_at is null) then raise exception 'required_agreements_missing' using errcode='42501';end if;
 select p.display_name into pname from public.pharmacies p join yakri_private.project_pharmacy_members m on m.pharmacy_id=p.id join yakri_private.project_pharmacy_links l on l.pharmacy_id=p.id where p.id=selected_pharmacy_id and p.data_source='yakri_project_test' and p.discontinued_at is null and l.review_status='approved' and m.user_id=caller and m.can_send;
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
