begin;
do $$
declare operator uuid := gen_random_uuid(); outsider uuid := gen_random_uuid(); target uuid := gen_random_uuid(); hidden uuid := gen_random_uuid(); failed boolean;
begin
  insert into auth.users(id,email,email_confirmed_at) values(operator,'listing-'||operator||'@yakri.invalid',now()),(outsider,'listing-'||outsider||'@yakri.invalid',now());
  insert into public.profiles(id) values(operator),(outsider) on conflict do nothing;
  insert into public.demo_pharmacy_operators(user_id) values(operator);
  insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version)
  values(target,'listing-'||target,'Synthetic listing target','Synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1'),
  (hidden,'listing-'||hidden,'Synthetic unapproved project','Synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'yakri_project_test','1');
  insert into public.pharmacies(source_pharmacy_id,display_name,address,location,data_source,data_source_version)
  select 'listing-'||operator||'-'||n,'Unrelated synthetic '||n,'Synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1' from generate_series(1,1000) n;
  insert into public.demo_inquiries(patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters,status,expires_at)
  values(operator,target,'Synthetic listing target','[]',1000,'queued',now()+interval '10 minutes'),
  (operator,target,'Synthetic listing target','[]',1000,'received',now()+interval '10 minutes'),
  (operator,target,'Synthetic listing target','[]',1000,'responded',now()+interval '10 minutes'),
  (operator,target,'Synthetic listing target','[]',1000,'queued',now()-interval '10 minutes'),
  (operator,hidden,'Synthetic unapproved project','[]',1000,'queued',now()+interval '10 minutes');
  perform set_config('request.jwt.claim.sub',operator::text,true);
  if not exists(select 1 from public.list_demo_operator_pharmacies() where pharmacy_id=target and pending_count=2) then raise exception 'pending_count_or_visibility_changed'; end if;
  if exists(select 1 from public.list_demo_operator_pharmacies() where pharmacy_id=hidden) then raise exception 'unapproved_project_leak'; end if;
  if exists(select 1 from public.list_demo_operator_pharmacies() where display_name like 'Unrelated synthetic%') then raise exception 'unrelated_pharmacy_leak'; end if;
  update public.pharmacies set discontinued_at=now() where id=target;
  if exists(select 1 from public.list_demo_operator_pharmacies() where pharmacy_id=target) then raise exception 'discontinued_pharmacy_leak'; end if;
  perform set_config('request.jwt.claim.sub',outsider::text,true);
  failed:=false;begin perform public.list_demo_operator_pharmacies();exception when insufficient_privilege then failed:=true;end;
  if not failed then raise exception 'unapproved_operator_bypass';end if;
  perform set_config('request.jwt.claim.sub',operator::text,true);
  update public.demo_pharmacy_operators set revoked_at=now() where user_id=operator;
  failed:=false;begin perform public.list_demo_operator_pharmacies();exception when insufficient_privilege then failed:=true;end;
  if not failed then raise exception 'revoked_operator_bypass';end if;
end $$;
rollback;
select 'listing candidates/pending counts/discontinued/project scope/approval/revocation passed; fixture rolled back' as verification;
