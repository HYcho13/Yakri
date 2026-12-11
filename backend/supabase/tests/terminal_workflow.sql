begin;
do $$
declare actor uuid:=gen_random_uuid(); outsider uuid:=gen_random_uuid(); sid uuid:=gen_random_uuid(); osid uuid:=gen_random_uuid();ph uuid:=gen_random_uuid();otherph uuid:=gen_random_uuid();req uuid:=gen_random_uuid();qid uuid:=gen_random_uuid();code text;items jsonb;bad jsonb;p jsonb;a jsonb;b jsonb;batch uuid;stamp text;failed boolean;
begin
 insert into auth.users(id,email,email_confirmed_at) values(actor,'stock-'||actor||'@yakri.invalid',now()),(outsider,'stock-'||outsider||'@yakri.invalid',now());
 insert into public.profiles(id) values(actor),(outsider) on conflict do nothing;
 insert into auth.sessions(id,user_id) values(sid,actor),(osid,outsider);
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version)
 values(ph,'stock-'||ph,'Synthetic stock pharmacy','Synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1'),
 (otherph,'stock-'||otherph,'Other synthetic pharmacy','Synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1');
 insert into public.staff_registration_requests(id,user_id,pharmacy_name,address,credential_kind,credential_last4,status) values(req,actor,'Synthetic stock pharmacy','Synthetic address','pharmacist_license','0000','approved');
 insert into yakri_private.pharmacist_access(user_id,pharmacy_id,request_id) values(actor,ph,req);
 insert into public.demo_pharmacy_operators(user_id) values(outsider);
 code:='inv-'||substr(actor::text,1,8);
 insert into public.medicines(product_code,display_name,data_source,data_source_version) values(code,'Synthetic stock product','qa','1');
 stamp:=to_char(now() at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS"Z"');
 items:=jsonb_build_array(jsonb_build_object('product_code',code,'display_name','Synthetic stock product','quantity','12','unit','정','as_of',stamp));
 perform set_config('request.jwt.claim.sub',actor::text,true);perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'session_id',sid)::text,true);
 if jsonb_array_length(public.inventory_pharmacies())<>1 then raise exception 'assigned_list_wrong';end if;
 failed:=false;begin perform public.inventory_list(otherph);exception when insufficient_privilege then failed:=true;end;if not failed then raise exception 'foreign_read';end if;
 bad:=jsonb_build_array((items->0)||jsonb_build_object('quantity','-1'));
 if public.inventory_prepare(ph,bad)->'batch_id'<>'null'::jsonb then raise exception 'negative_preview_allowed';end if;
 if public.inventory_prepare(ph,items||items)->'batch_id'<>'null'::jsonb then raise exception 'duplicate_code_allowed';end if;
 if public.inventory_prepare(ph,jsonb_build_array((items->0)||jsonb_build_object('patient_name','Synthetic forbidden')))->'batch_id'<>'null'::jsonb then raise exception 'unknown_columns_allowed';end if;
 if public.inventory_prepare(ph,jsonb_build_array((items->0)||jsonb_build_object('display_name','Wrong name')))->'batch_id'<>'null'::jsonb then raise exception 'name_mismatch_allowed';end if;
 p:=public.inventory_prepare(ph,items);batch:=(p->>'batch_id')::uuid;
 if batch is null or (public.inventory_list(ph)->>'total')::int<>0 then raise exception 'preview_mutated_stock';end if;
 perform public.inventory_commit(batch);perform public.inventory_commit(batch);
 if not exists(select 1 from yakri_private.pharmacy_inventory where pharmacy_id=ph and product_code=code and quantity=12 and version=1) then raise exception 'commit_or_idempotency_failed';end if;
 insert into public.demo_inquiries(id,patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
 values(qid,outsider,ph,'Synthetic stock pharmacy',
   jsonb_build_array(jsonb_build_object('productCode',code,'displayName','Synthetic stock product')),1000);
 if (public.inventory_shadow_status(ph)->>'enabled')::boolean then
   raise exception 'shadow_not_off_by_default';
 end if;
 failed:=false;
 begin perform public.inventory_shadow_trial(ph,qid,array[0],3);
 exception when insufficient_privilege then failed:=true;end;
 if not failed then raise exception 'shadow_disabled_bypassed';end if;
 perform public.inventory_shadow_status(ph,true);
 if public.inventory_shadow_trial(ph,qid,array[]::integer[],3)->>'outcome'<>'notAllowed'
    or public.inventory_shadow_trial(ph,qid,array[0],3)->>'outcome'<>'allAtOrAboveThreshold' then
   raise exception 'shadow_stock_decision_wrong';
 end if;
 if (select status from public.demo_inquiries where id=qid)<>'queued'
    or (public.inventory_shadow_status(ph)->>'trials')::int<>1 then
   raise exception 'shadow_mutated_inquiry_or_duplicated_trial';
 end if;
 perform public.receive_demo_operator_inquiry(qid);

 perform public.terminal_response_action(qid,'respond','qa-response','{"statuses":["available"],"valid_minutes":60,"memo_codes":[0,3]}');
 perform public.terminal_response_action(qid,'respond','qa-response','{"statuses":["available"],"valid_minutes":60,"memo_codes":[0,3]}');
 if not exists(select 1 from public.demo_inquiries where id=qid and response_expires_at=responded_at+interval '60 minutes' and response_memos='[0,3]'::jsonb) then raise exception 'terminal_lifetime_or_memos';end if;
 perform public.terminal_response_action(qid,'extend','qa-extend','{}');
 perform public.terminal_response_action(qid,'withdraw','qa-withdraw','{}');
 if not exists(select 1 from public.demo_inquiries where id=qid and status='received' and response_items='[]'::jsonb) then raise exception 'terminal_withdraw';end if;
 perform public.terminal_intake(ph,30,false);
 failed:=false;begin
 insert into public.demo_inquiries(patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters) values(outsider,ph,'Synthetic stock pharmacy',jsonb_build_array(jsonb_build_object('productCode',code,'displayName','Synthetic stock product')),1000);
 exception when sqlstate 'PT409' then failed:=true;end;
 if not failed then raise exception 'terminal_pause_bypass';end if;
 perform public.terminal_intake(ph,0,true);

 perform public.respond_demo_inquiry(qid,'[{"item_position":0,"status":"available"}]');
 -- Separate HTTP calls use separate transactions. Reproduce their timestamp order in this rolled-back fixture.
 update public.demo_inquiries set responded_at=clock_timestamp() where id=qid;
 if (public.inventory_shadow_status(ph)->>'matches')::int<>1 then
   raise exception 'shadow_manual_comparison_missing';
 end if;

 a:=public.inventory_prepare(ph,jsonb_build_array((items->0)||jsonb_build_object('quantity','13')));
 b:=public.inventory_prepare(ph,jsonb_build_array((items->0)||jsonb_build_object('quantity','14')));
 perform public.inventory_commit((a->>'batch_id')::uuid);
 failed:=false;begin perform public.inventory_commit((b->>'batch_id')::uuid);exception when sqlstate 'PT409' then failed:=true;end;if not failed then raise exception 'concurrent_overwrite';end if;
 if public.inventory_prepare(ph,jsonb_build_array((items->0)||jsonb_build_object('as_of','2000-01-01T00:00:00Z')))->'batch_id'<>'null'::jsonb then raise exception 'stale_overwrite_allowed';end if;

 a:=public.inventory_prepare(ph,jsonb_build_array((items->0)||jsonb_build_object('quantity','15')));
 update yakri_private.inventory_batches set expires_at=now()-interval '1 second' where id=(a->>'batch_id')::uuid;
 failed:=false;begin perform public.inventory_commit((a->>'batch_id')::uuid);exception when invalid_parameter_value then failed:=true;end;if not failed then raise exception 'expired_preview_accepted';end if;
 delete from auth.sessions where id=sid;
 failed:=false;begin perform public.inventory_list(ph);exception when insufficient_privilege then failed:=true;end;if not failed then raise exception 'deleted_session_accepted';end if;
 insert into auth.sessions(id,user_id) values(sid,actor);
 update yakri_private.pharmacist_access set revoked_at=now() where user_id=actor;
 failed:=false;begin perform public.inventory_commit((b->>'batch_id')::uuid);exception when insufficient_privilege then failed:=true;end;if not failed then raise exception 'revocation_bypassed';end if;
 perform set_config('request.jwt.claim.sub',outsider::text,true);perform set_config('request.jwt.claims',jsonb_build_object('sub',outsider,'session_id',osid)::text,true);
 failed:=false;begin perform public.terminal_intake(ph);exception when insufficient_privilege then failed:=true;end;if not failed then raise exception 'global_operator_terminal_access';end if;
 if jsonb_array_length(public.inventory_pharmacies())<>0 then raise exception 'demo_operator_gained_inventory';end if;
 failed:=false;begin perform public.inventory_list(ph);exception when insufficient_privilege then failed:=true;end;if not failed then raise exception 'global_demo_read';end if;
 failed:=false;begin perform public.inventory_commit(batch);exception when insufficient_privilege then failed:=true;end;if not failed then raise exception 'foreign_batch_commit';end if;
 failed:=false;begin perform public.inventory_shadow_status(ph,true);exception when insufficient_privilege then failed:=true;end;
 if not failed then raise exception 'foreign_shadow_settings';end if;
 if has_table_privilege('authenticated','yakri_private.inventory_shadow_trials','select')
    or has_function_privilege('anon','public.inventory_shadow_status(uuid,boolean)','execute') then
   raise exception 'direct_shadow_access_leak';
 end if;
 if has_table_privilege('authenticated','yakri_private.pharmacy_inventory','select') or has_function_privilege('anon','public.inventory_commit(uuid)','execute') then raise exception 'direct_access_leak';end if;
 delete from auth.users where id=actor;
 if not exists(select 1 from yakri_private.pharmacy_inventory where pharmacy_id=ph) then raise exception 'operational_stock_deleted_with_actor';end if;
end;$$;
rollback;
select 'terminal manual TTL/memo/extension/withdrawal/intake/assigned-scope plus inventory regression passed; rolled back' as verification;
