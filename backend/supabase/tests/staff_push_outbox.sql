-- All test data and temporary Vault values are rolled back by caller.
do $$
declare
 actor uuid:=gen_random_uuid(); outsider uuid:=gen_random_uuid(); sid uuid:=gen_random_uuid(); osid uuid:=gen_random_uuid();
 ph uuid:=gen_random_uuid(); otherph uuid:=gen_random_uuid(); req uuid:=gen_random_uuid(); oreq uuid:=gen_random_uuid();
 device uuid:=gen_random_uuid(); other_device uuid:=gen_random_uuid(); project_device uuid:=gen_random_uuid(); project_ph uuid:=gen_random_uuid(); project_claim uuid:=gen_random_uuid(); iid uuid:=gen_random_uuid(); off_iid uuid:=gen_random_uuid();
 code text:='qa-push-'||substr(gen_random_uuid()::text,1,12); job uuid; lease uuid; lease2 uuid; dl uuid; arr jsonb; failed boolean;
 key text:='SYNTHETIC-ONLY-KEY-01234567890123456789';
begin
 if has_table_privilege('authenticated','yakri_private.staff_push_outbox','SELECT')
 or has_table_privilege('anon','yakri_private.staff_push_deliveries','SELECT')
 or has_table_privilege('authenticated','yakri_private.staff_push_health','SELECT')
 or has_function_privilege('authenticated','public.staff_push_worker_claim_jobs(integer)','execute')
 or has_function_privilege('anon','public.staff_push_worker_begin_tick()','execute')
 or has_function_privilege('anon','public.staff_push_worker_targets(uuid,uuid)','execute')
 or not has_function_privilege('service_role','public.staff_push_worker_claim_jobs(integer)','execute')
 then raise exception 'worker_privilege_error'; end if;
 if not (select relrowsecurity from pg_class where oid='yakri_private.staff_push_outbox'::regclass)
 or not (select relrowsecurity from pg_class where oid='yakri_private.staff_push_deliveries'::regclass)
 then raise exception 'outbox_rls_missing'; end if;
 -- Duplicate Vault names are rejected defensively even where the Vault
 -- installation itself enforces a unique index on non-null names.
 if yakri_private.staff_push_config_valid(2,'on',1,key)
 or yakri_private.staff_push_config_valid(1,'on',2,key)
 or yakri_private.staff_push_config_valid(0,null,1,key)
 or yakri_private.staff_push_config_valid(1,'off',1,key)
 or not yakri_private.staff_push_config_valid(1,'on',1,key)
 then raise exception 'duplicate_or_invalid_vault_config_accepted'; end if;
 if (select yakri_private.staff_push_config_valid(
      count(*) filter(where name='enabled'),min(value) filter(where name='enabled'),
      count(*) filter(where name='key'),min(value) filter(where name='key'))
     from (values ('enabled','on'),('enabled','off'),('key',key)) fixture(name,value))
 then raise exception 'duplicate_on_off_accepted'; end if;
 if (select yakri_private.staff_push_config_valid(
      count(*) filter(where name='enabled'),min(value) filter(where name='enabled'),
      count(*) filter(where name='key'),min(value) filter(where name='key'))
     from (values ('enabled','on'),('key',key),('key',key||'other')) fixture(name,value))
 then raise exception 'duplicate_token_keys_accepted'; end if;
 if public.staff_push_worker_enabled() or public.staff_push_worker_begin_tick() then raise exception 'disabled_tick_started'; end if;
 insert into auth.users(id,email,email_confirmed_at) values(actor,actor||'@yakri.invalid',now()),(outsider,outsider||'@yakri.invalid',now());
 insert into public.profiles(id) values(actor),(outsider) on conflict do nothing;
 insert into auth.sessions(id,user_id) values(sid,actor),(osid,outsider);
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version,is_demo_participating)
 values(ph,'push-'||ph,'Synthetic pharmacy','synthetic',extensions.st_setsrid(extensions.st_makepoint(126.671,37.641),4326)::extensions.geography,'qa-outbox','1',true),
 (otherph,'push-'||otherph,'Other pharmacy','synthetic',extensions.st_setsrid(extensions.st_makepoint(126.671,37.641),4326)::extensions.geography,'qa-outbox','1',true);
 insert into public.staff_registration_requests(id,user_id,pharmacy_name,address,credential_kind,credential_last4,status) values
 (req,actor,'Synthetic pharmacy','synthetic','pharmacist_license','0000','approved'),(oreq,outsider,'Other pharmacy','synthetic','pharmacist_license','0000','approved');
 insert into yakri_private.pharmacist_access(user_id,pharmacy_id,request_id) values(actor,ph,req),(outsider,otherph,oreq);
 insert into public.medicines(product_code,display_name,data_source,data_source_version) values(code,'Synthetic medicine','qa-outbox','1');
 -- No Vault values: enqueue is closed and ordinary inquiry creation is unaffected.
 if yakri_private.staff_push_is_enabled() then raise exception 'test_requires_push_disabled'; end if;
 insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
 values(off_iid,actor,ph,'Synthetic pharmacy',jsonb_build_array(jsonb_build_object('displayName','Synthetic medicine','productCode',code)),1000);
 if exists(select 1 from yakri_private.staff_push_outbox where inquiry_id=off_iid) then raise exception 'default_not_closed'; end if;
 perform vault.create_secret(key,'yakri_staff_push_token_key');
 perform vault.create_secret('on','yakri_staff_push_enabled');
 if not public.staff_push_worker_enabled() or not public.staff_push_worker_begin_tick() or public.staff_push_worker_begin_tick() then raise exception 'worker_tick_not_rate_limited'; end if;
 insert into yakri_private.staff_push_devices(id,owner_id,session_id,pharmacy_id,installation_id,provider,token_cipher,token_mac) values
 (device,actor,sid,ph,gen_random_uuid(),'fcm',extensions.pgp_sym_encrypt('synthetic-token-a',key),extensions.hmac('synthetic-token-a',key,'sha256')),
 (other_device,outsider,osid,otherph,gen_random_uuid(),'fcm',extensions.pgp_sym_encrypt('synthetic-token-b',key),extensions.hmac('synthetic-token-b',key,'sha256'));
 insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
 values(iid,actor,ph,'Synthetic pharmacy',jsonb_build_array(jsonb_build_object('displayName','Synthetic medicine','productCode',code)),1000);
 select o.id into job from yakri_private.staff_push_outbox o where o.inquiry_id=iid;
 if job is null then raise exception 'enqueue_missing'; end if;
 select job_lease into lease from public.staff_push_worker_claim_jobs(10) where job_id=job;
 if lease is null or exists(select 1 from public.staff_push_worker_claim_jobs(10) where job_id=job) then raise exception 'job_lease_not_exclusive'; end if;
 arr:=public.staff_push_worker_targets(job,lease);
 if jsonb_array_length(arr)<>1 or (arr->0->>'id')::uuid<>device or arr->0->>'token'<>'synthetic-token-a' then raise exception 'target_scope_error'; end if;
 if not public.staff_push_worker_eligible(job,lease,device,actor) or public.staff_push_worker_eligible(job,lease,other_device,outsider) then raise exception 'eligibility_scope_error'; end if;
 update yakri_private.pharmacist_access set revoked_at=now() where user_id=actor and pharmacy_id=ph;
 if public.staff_push_worker_eligible(job,lease,device,actor) or public.staff_push_worker_claim_delivery(job,lease,device) is not null then raise exception 'revoked_scope_accepted'; end if;
 update yakri_private.pharmacist_access set revoked_at=null where user_id=actor and pharmacy_id=ph;
 dl:=public.staff_push_worker_claim_delivery(job,lease,device);
 if dl is null or public.staff_push_worker_claim_delivery(job,lease,device) is not null then raise exception 'delivery_lease_not_exclusive'; end if;
 failed:=false; begin perform public.staff_push_worker_finish_delivery(job,lease,gen_random_uuid(),'sent'); exception when insufficient_privilege then failed:=true; end;
 if not failed then raise exception 'wrong_delivery_lease_accepted'; end if;
 perform public.staff_push_worker_finish_delivery(job,lease,dl,'retry');
 perform public.staff_push_worker_finish_job(job,lease,false);
 if (select status from yakri_private.staff_push_outbox where id=job)<>'pending' then raise exception 'retry_marked_complete'; end if;
 update yakri_private.staff_push_outbox set next_attempt_at=now()-interval '1 second' where id=job;
 update yakri_private.staff_push_deliveries set next_attempt_at=now()-interval '1 second' where job_id=job;
 select job_lease into lease2 from public.staff_push_worker_claim_jobs(10) where job_id=job;
 if lease2 is null or lease2=lease then raise exception 'retry_job_not_reclaimed'; end if;
 dl:=public.staff_push_worker_claim_delivery(job,lease2,device);
 if dl is null then raise exception 'retry_delivery_not_reclaimed'; end if;
 perform public.staff_push_worker_finish_delivery(job,lease2,dl,'sent');
 if jsonb_array_length(public.staff_push_worker_targets(job,lease2))<>0 then raise exception 'delivered_target_returned_again'; end if;
 perform public.staff_push_worker_finish_job(job,lease2,false);
 if (select status from yakri_private.staff_push_outbox where id=job)<>'done' then raise exception 'successful_job_not_complete'; end if;
 if exists(select 1 from yakri_private.staff_push_deliveries where job_id=job and status<>'sent') then raise exception 'delivery_result_not_saved'; end if;
 -- New request becomes ineligible immediately after manual receipt.
 iid:=gen_random_uuid();
 insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
 values(iid,actor,ph,'Synthetic pharmacy',jsonb_build_array(jsonb_build_object('displayName','Synthetic medicine','productCode',code)),1000);
 select o.id into job from yakri_private.staff_push_outbox o where o.inquiry_id=iid;
 select job_lease into lease from public.staff_push_worker_claim_jobs(10) where job_id=job;
 update public.demo_inquiries set status='received',received_at=now() where id=iid;
 if public.staff_push_worker_pending(job,lease) or public.staff_push_worker_claim_delivery(job,lease,device) is not null then raise exception 'received_inquiry_not_cancelled'; end if;
 perform public.staff_push_worker_finish_job(job,lease,true);
 if (select status from yakri_private.staff_push_outbox where id=job)<>'done' then raise exception 'received_job_not_ended'; end if;
 -- Expired leases recover after worker crash; stale workers cannot complete them.
 iid:=gen_random_uuid();
 insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
 values(iid,actor,ph,'Synthetic pharmacy',jsonb_build_array(jsonb_build_object('displayName','Synthetic medicine','productCode',code)),1000);
 select o.id into job from yakri_private.staff_push_outbox o where o.inquiry_id=iid;
 select job_lease into lease from public.staff_push_worker_claim_jobs(10) where job_id=job;
 dl:=public.staff_push_worker_claim_delivery(job,lease,device);
 update yakri_private.staff_push_outbox set lease_until=now()-interval '1 second' where id=job;
 update yakri_private.staff_push_deliveries set lease_until=now()-interval '1 second' where job_id=job;
 select job_lease into lease2 from public.staff_push_worker_claim_jobs(10) where job_id=job;
 if lease2 is null or lease2=lease then raise exception 'crashed_job_not_reclaimed'; end if;
 failed:=false; begin perform public.staff_push_worker_finish_delivery(job,lease,dl,'sent'); exception when insufficient_privilege then failed:=true; end;
 if not failed then raise exception 'stale_job_lease_accepted'; end if;
 dl:=public.staff_push_worker_claim_delivery(job,lease2,device);
 if dl is null then raise exception 'crashed_delivery_not_reclaimed'; end if;
 perform public.staff_push_worker_finish_delivery(job,lease2,dl,'sent');
 perform public.staff_push_worker_finish_job(job,lease2,false);
 -- If completion fails while a device lease remains live, do not exhaust
 -- job attempts before that lease can be recovered.
 iid:=gen_random_uuid();
 insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
 values(iid,actor,ph,'Synthetic pharmacy',jsonb_build_array(jsonb_build_object('displayName','Synthetic medicine','productCode',code)),1000);
 select o.id into job from yakri_private.staff_push_outbox o where o.inquiry_id=iid;
 select job_lease into lease from public.staff_push_worker_claim_jobs(10) where job_id=job;
 dl:=public.staff_push_worker_claim_delivery(job,lease,device);
 perform public.staff_push_worker_finish_job(job,lease,false);
 if (select status from yakri_private.staff_push_outbox where id=job)<>'pending'
 or (select next_attempt_at from yakri_private.staff_push_outbox where id=job) < (select lease_until from yakri_private.staff_push_deliveries where job_id=job and device_id=device)
 then raise exception 'live_device_lease_not_respected'; end if;
 update yakri_private.staff_push_outbox set next_attempt_at=now()-interval '1 second' where id=job;
 update yakri_private.staff_push_deliveries set lease_until=now()-interval '1 second' where job_id=job;
 select job_lease into lease2 from public.staff_push_worker_claim_jobs(10) where job_id=job;
 dl:=public.staff_push_worker_claim_delivery(job,lease2,device);
 if dl is null then raise exception 'device_recovery_after_wait_failed'; end if;
 perform public.staff_push_worker_finish_delivery(job,lease2,dl,'sent');
 perform public.staff_push_worker_finish_job(job,lease2,false);
 -- Project-pharmacy access requires current approved membership and operator role.
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version)
 values(project_ph,'push-project-'||project_ph,'Synthetic project pharmacy','synthetic',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'yakri_project_test','1');
 insert into public.pharmacy_claim_requests(id,user_id,pharmacy_name,address) values(project_claim,actor,'Synthetic project pharmacy','synthetic');
 insert into yakri_private.project_pharmacy_links(claim_id,pharmacy_id,connected_by,review_status) values(project_claim,project_ph,actor,'approved');
 insert into yakri_private.project_pharmacy_members(pharmacy_id,user_id,can_receive) values(project_ph,actor,true);
 insert into public.demo_pharmacy_operators(user_id) values(actor) on conflict(user_id) do update set revoked_at=null;
 insert into yakri_private.staff_push_devices(id,owner_id,session_id,pharmacy_id,installation_id,provider,token_cipher,token_mac)
 values(project_device,actor,sid,project_ph,gen_random_uuid(),'fcm',extensions.pgp_sym_encrypt('synthetic-project-token',key),extensions.hmac('synthetic-project-token',key,'sha256'));
 iid:=gen_random_uuid();
 insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
 values(iid,actor,project_ph,'Synthetic project pharmacy',jsonb_build_array(jsonb_build_object('displayName','Synthetic medicine','productCode',code)),1000);
 select o.id into job from yakri_private.staff_push_outbox o where o.inquiry_id=iid;
 select job_lease into lease from public.staff_push_worker_claim_jobs(10) where job_id=job;
 if not public.staff_push_worker_eligible(job,lease,project_device,actor) then raise exception 'project_allowed_missing'; end if;
 update yakri_private.project_pharmacy_links set review_status='revoked' where pharmacy_id=project_ph;
 if public.staff_push_worker_eligible(job,lease,project_device,actor) then raise exception 'project_revoked_approval_allowed'; end if;
 update yakri_private.project_pharmacy_links set review_status='approved' where pharmacy_id=project_ph;
 update yakri_private.project_pharmacy_members set can_receive=false where pharmacy_id=project_ph and user_id=actor;
 if public.staff_push_worker_eligible(job,lease,project_device,actor) then raise exception 'project_revoked_membership_allowed'; end if;
 update yakri_private.project_pharmacy_members set can_receive=true where pharmacy_id=project_ph and user_id=actor;
 update public.demo_pharmacy_operators set revoked_at=now() where user_id=actor;
 if public.staff_push_worker_eligible(job,lease,project_device,actor) then raise exception 'project_revoked_operator_allowed'; end if;
 update public.demo_pharmacy_operators set revoked_at=null where user_id=actor;
 update auth.sessions set not_after=now()-interval '1 second' where id=sid;
 if public.staff_push_worker_eligible(job,lease,project_device,actor) then raise exception 'expired_session_allowed'; end if;
 update auth.sessions set not_after=null where id=sid;
 perform public.staff_push_worker_finish_job(job,lease,false);
 -- A hard-invalid FCM token removes only the corresponding device.
 iid:=gen_random_uuid();
 insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
 values(iid,actor,ph,'Synthetic pharmacy',jsonb_build_array(jsonb_build_object('displayName','Synthetic medicine','productCode',code)),1000);
 select o.id into job from yakri_private.staff_push_outbox o where o.inquiry_id=iid;
 select job_lease into lease from public.staff_push_worker_claim_jobs(10) where job_id=job;
 dl:=public.staff_push_worker_claim_delivery(job,lease,device);
 perform public.staff_push_worker_finish_delivery(job,lease,dl,'invalid_token');
 if exists(select 1 from yakri_private.staff_push_devices where id=device) or not exists(select 1 from yakri_private.staff_push_devices where id=other_device) then raise exception 'invalid_token_scope_error'; end if;
 perform public.staff_push_worker_finish_job(job,lease,false);
 -- Synthetic Vault failure is isolated: the primary inquiry still commits.
 execute 'create or replace function yakri_private.staff_push_is_enabled() returns boolean language plpgsql stable security definer set search_path='''' as $f$ begin raise exception ''synthetic_fault''; end; $f$';
 iid:=gen_random_uuid();
 insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
 values(iid,actor,ph,'Synthetic pharmacy',jsonb_build_array(jsonb_build_object('displayName','Synthetic medicine','productCode',code)),1000);
 if not exists(select 1 from public.demo_inquiries where id=iid) then raise exception 'push_failure_blocked_inquiry'; end if;
 if exists(select 1 from yakri_private.staff_push_outbox where inquiry_id=iid) then raise exception 'synthetic_fault_enqueued'; end if;
 if (select enqueue_failures from yakri_private.staff_push_health where singleton)<>1 then raise exception 'push_failure_metric_missing'; end if;
end; $$;
select 'push outbox default-off, tenant eligibility, job/delivery leases, retry, receipt suppression, invalid token and permissions passed' as verification;
