-- Synthetic identities only; no real account, role, inquiry, or email is changed.
begin;
select set_config('yakri.test.owner',gen_random_uuid()::text,true),set_config('yakri.test.staff',gen_random_uuid()::text,true),set_config('yakri.test.inquiry',gen_random_uuid()::text,true);
insert into auth.users(id,email,raw_user_meta_data) values
(current_setting('yakri.test.owner')::uuid,'pf-owner-'||current_setting('yakri.test.owner')||'@example.invalid','{"role":"staff"}'),
(current_setting('yakri.test.staff')::uuid,'pf-staff-'||current_setting('yakri.test.staff')||'@example.invalid','{}');
insert into public.profiles(id) values(current_setting('yakri.test.owner')::uuid),(current_setting('yakri.test.staff')::uuid) on conflict(id) do nothing;
insert into public.demo_pharmacy_operators(user_id) values(current_setting('yakri.test.staff')::uuid);
insert into public.medicines(product_code,display_name,data_source,data_source_version) values('__yakri_staff_acl__','Synthetic item','test fixture','staff-only ACL');
insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
select current_setting('yakri.test.inquiry')::uuid,current_setting('yakri.test.owner')::uuid,id,'Synthetic test pharmacy','[{"displayName":"Synthetic item","productCode":"__yakri_staff_acl__"}]',1000
from public.pharmacies where discontinued_at is null limit 1;
set local role authenticated;
select set_config('request.jwt.claim.sub',current_setting('yakri.test.owner'),true);
do $$ declare denied boolean; target uuid:=current_setting('yakri.test.inquiry')::uuid;
begin
 if not exists(select 1 from public.demo_inquiries where id=target and status='queued') then raise exception 'Owner read failed'; end if;
 denied:=false; begin perform public.receive_demo_inquiry(target); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'Owner receipt allowed'; end if;
 denied:=false; begin perform public.receive_demo_operator_inquiry(target); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'Metadata staff role bypassed approval'; end if;
 denied:=false; begin perform public.respond_demo_inquiry(target,'[{"item_position":0,"status":"available"}]'); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'Owner response allowed'; end if;
end $$;
select set_config('request.jwt.claim.sub',current_setting('yakri.test.staff'),true);
do $$ declare target uuid:=current_setting('yakri.test.inquiry')::uuid;
begin
 perform public.receive_demo_operator_inquiry(target);
 perform public.respond_demo_inquiry(target,'[{"item_position":0,"status":"checking"}]');
end $$;
reset role;
do $$ begin
 if not exists(select 1 from public.demo_inquiries where id=current_setting('yakri.test.inquiry')::uuid and status='responded' and response_expires_at>now()) then raise exception 'Staff response failed'; end if;
end $$;
update public.demo_pharmacy_operators set revoked_at=now() where user_id=current_setting('yakri.test.staff')::uuid;
set local role authenticated;
do $$ declare denied boolean:=false;
begin
 begin perform public.list_demo_operator_pharmacies(); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'Revoked staff retained access'; end if;
end $$;
reset role;
rollback;
select 'PASS: owner read; owner/metadata receipt and response denied; approved staff receipt and response; revoked staff denied; synthetic fixtures rolled back' as verification;
