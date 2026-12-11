-- Run only against the owner's new Yakri QA project, after the two users exist.
-- No passwords, fabricated licensing evidence, agreements, or review-admin grants.
begin;
do $$
declare patient uuid; staff uuid; pharmacy uuid; claim uuid;
begin
 if current_database() <> 'postgres' then raise exception 'unexpected_database'; end if;
 select id into strict patient from auth.users where email='yakri-patient@example.com' and email_confirmed_at is not null and deleted_at is null;
 select id into strict staff from auth.users where email='yakri-staff@example.com' and email_confirmed_at is not null and deleted_at is null;
 if patient=staff then raise exception 'separate_accounts_required'; end if;
 if not exists(select 1 from public.profiles where id=patient and deleted_at is null)
 or not exists(select 1 from public.profiles where id=staff and deleted_at is null) then raise exception 'active_profiles_required'; end if;

 select id into pharmacy from public.pharmacies where source_pharmacy_id='yakri-owner-presentation-20261211';
 if pharmacy is null then
  insert into public.pharmacies(source_pharmacy_id,display_name,address,location,data_source,data_source_version,is_participating,is_demo_participating)
  values('yakri-owner-presentation-20261211','약리 발표용 가상 약국','프로젝트 가상 약국 · 실제 위치 없음',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'yakri_project_test','2026-12-11',false,false)
  returning id into pharmacy;
 end if;
 if not exists(select 1 from public.pharmacies where id=pharmacy and data_source='yakri_project_test' and not is_participating and not is_demo_participating and verified_at is null and discontinued_at is null) then raise exception 'qa_pharmacy_required'; end if;
 select id into claim from public.pharmacy_claim_requests where user_id=patient and note='owner-presentation-bootstrap-20261211';
 if claim is null then
  insert into public.pharmacy_claim_requests(user_id,pharmacy_name,address,note)
  values(patient,'약리 발표용 가상 약국','프로젝트 가상 약국 · 실제 위치 없음','owner-presentation-bootstrap-20261211') returning id into claim;
 end if;
 -- Owner-authorized QA bootstrap via the management connection. No human review is fabricated.
 insert into yakri_private.project_pharmacy_links(claim_id,pharmacy_id,connected_by,review_status,approved_at)
 values(claim,pharmacy,staff,'approved',now()) on conflict(claim_id) do nothing;
 if not exists(select 1 from yakri_private.project_pharmacy_links where claim_id=claim and pharmacy_id=pharmacy and review_status='approved') then raise exception 'existing_link_requires_review'; end if;
 insert into public.demo_pharmacy_operators(user_id) values(staff) on conflict(user_id) do nothing;
 if exists(select 1 from public.demo_pharmacy_operators where user_id=staff and revoked_at is not null) then raise exception 'operator_was_revoked'; end if;
 insert into yakri_private.project_pharmacy_members(pharmacy_id,user_id,can_send,can_receive)
 values(pharmacy,patient,true,false),(pharmacy,staff,false,true) on conflict(pharmacy_id,user_id) do nothing;
 if (select count(*) from yakri_private.project_pharmacy_members where pharmacy_id=pharmacy and ((user_id=patient and can_send and not can_receive) or (user_id=staff and can_receive and not can_send)))<>2 then raise exception 'unexpected_existing_membership'; end if;
end; $$;
commit;
select p.display_name,p.is_participating,p.is_demo_participating,l.review_status,
 count(*) filter(where m.can_send) as patient_members,count(*) filter(where m.can_receive) as staff_members
from public.pharmacies p join yakri_private.project_pharmacy_links l on l.pharmacy_id=p.id
join yakri_private.project_pharmacy_members m on m.pharmacy_id=p.id
where p.source_pharmacy_id='yakri-owner-presentation-20261211'
group by p.id,l.review_status;
