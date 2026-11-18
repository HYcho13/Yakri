do $$
declare actor uuid:=gen_random_uuid(); outsider uuid:=gen_random_uuid(); sid uuid:=gen_random_uuid(); osid uuid:=gen_random_uuid(); ph uuid:=gen_random_uuid(); otherph uuid:=gen_random_uuid(); req uuid:=gen_random_uuid(); oreq uuid:=gen_random_uuid(); projectph uuid:=gen_random_uuid(); claim uuid:=gen_random_uuid(); projectinstallation uuid:=gen_random_uuid(); installation uuid:=gen_random_uuid(); device uuid; second uuid; failed boolean; token text:='synthetic-fcm-token-not-real';
begin
 insert into auth.users(id,email,email_confirmed_at) values(actor,'push-'||actor||'@yakri.invalid',now()),(outsider,'push-'||outsider||'@yakri.invalid',now());
 insert into public.profiles(id) values(actor),(outsider) on conflict do nothing;
 insert into auth.sessions(id,user_id) values(sid,actor),(osid,outsider);
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version)
 values(ph,'push-'||ph,'Synthetic pharmacy','Synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1'),
 (otherph,'push-'||otherph,'Other pharmacy','Synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1');
 insert into public.staff_registration_requests(id,user_id,pharmacy_name,address,credential_kind,credential_last4,status) values
 (req,actor,'Synthetic pharmacy','Synthetic address','pharmacist_license','0000','approved'),
 (oreq,outsider,'Other pharmacy','Synthetic address','pharmacist_license','0000','approved');
 insert into yakri_private.pharmacist_access(user_id,pharmacy_id,request_id) values(actor,ph,req),(outsider,otherph,oreq);
 perform set_config('request.jwt.claim.sub',actor::text,true);
 perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'session_id',sid)::text,true);
 failed:=false; begin perform public.register_staff_push_device(ph,installation,'fcm',token,false,actor); exception when insufficient_privilege then failed:=true; end;
 if not failed then raise exception 'unconsented_registration'; end if;
 failed:=false; begin perform public.register_staff_push_device(otherph,installation,'fcm',token,true,actor); exception when insufficient_privilege then failed:=true; end;
 if not failed then raise exception 'foreign_scope_registration'; end if;
 failed:=false; begin perform public.register_staff_push_device(ph,installation,'fcm',token,true,actor); exception when object_not_in_prerequisite_state then failed:=true; end;
 if not failed then raise exception 'unconfigured_vault_accepted'; end if;
 perform vault.create_secret(repeat('test-only-key-',4),'yakri_staff_push_token_key');
 failed:=false; begin perform public.register_staff_push_device(ph,installation,'fcm',token,true,outsider); exception when insufficient_privilege then failed:=true; end;
 if not failed then raise exception 'expected_owner_mismatch_registration'; end if;
 device:=public.register_staff_push_device(ph,installation,'fcm',token,true,actor);
 failed:=false; begin perform public.unregister_staff_push_device(installation,outsider); exception when insufficient_privilege then failed:=true; end;
 if not failed then raise exception 'expected_owner_mismatch_unregistration'; end if;
 if device is null or exists(select 1 from yakri_private.staff_push_devices where id=device and encode(token_cipher,'escape')=token) then raise exception 'token_not_encrypted'; end if;
 second:=public.register_staff_push_device(ph,installation,'fcm','synthetic-fcm-token-rotated',true,actor);
 if second<>device or (select count(*) from yakri_private.staff_push_devices where owner_id=actor)<>1 then raise exception 'token_refresh_duplicate'; end if;
 failed:=false; begin perform vault.create_secret(repeat('second-test-key-',4),'yakri_staff_push_token_key'); exception when unique_violation then failed:=true; end;
 if not failed then raise exception 'duplicate_vault_name_allowed'; end if;
 perform set_config('request.jwt.claim.sub',outsider::text,true);
 perform set_config('request.jwt.claims',jsonb_build_object('sub',outsider,'session_id',osid)::text,true);
 failed:=false; begin perform public.register_staff_push_device(otherph,installation,'fcm','synthetic-outsider-token',true,outsider); exception when insufficient_privilege then failed:=true; end;
 if not failed then raise exception 'foreign_device_takeover'; end if;
 perform public.unregister_staff_push_device(installation,outsider);
 if not exists(select 1 from yakri_private.staff_push_devices where id=device) then raise exception 'other_account_removed_device'; end if;
 insert into public.demo_pharmacy_operators(user_id) values(outsider);
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version)
 values(projectph,'push-project-'||projectph,'Synthetic project pharmacy','Synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'yakri_project_test','1');
 insert into public.pharmacy_claim_requests(id,user_id,pharmacy_name,address) values(claim,actor,'Synthetic project pharmacy','Synthetic address');
 insert into yakri_private.project_pharmacy_links(claim_id,pharmacy_id,connected_by,review_status,approved_by,approved_at)
 values(claim,projectph,actor,'approved',actor,now());
 failed:=false; begin perform public.register_staff_push_device(projectph,projectinstallation,'fcm','synthetic-project-token',true,outsider); exception when insufficient_privilege then failed:=true; end;
 if not failed then raise exception 'global_operator_only_gained_scope'; end if;
 insert into yakri_private.project_pharmacy_members(pharmacy_id,user_id,can_receive) values(projectph,outsider,true);
 second:=public.register_staff_push_device(projectph,projectinstallation,'fcm','synthetic-project-token',true,outsider);
 if second is null then raise exception 'approved_project_staff_denied'; end if;
 update yakri_private.project_pharmacy_members set can_receive=false where pharmacy_id=projectph and user_id=outsider;
 failed:=false; begin perform public.register_staff_push_device(projectph,projectinstallation,'fcm','synthetic-project-token',true,outsider); exception when insufficient_privilege then failed:=true; end;
 if not failed then raise exception 'project_scope_revocation_bypassed'; end if;
 perform set_config('request.jwt.claim.sub',actor::text,true);
 perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'session_id',sid)::text,true);
 update yakri_private.pharmacist_access set revoked_at=now() where user_id=actor;
 failed:=false; begin perform public.register_staff_push_device(ph,installation,'fcm',token,true,actor); exception when insufficient_privilege then failed:=true; end;
 if not failed then raise exception 'revoked_scope_accepted'; end if;
 perform public.unregister_staff_push_device(installation,actor);
 if exists(select 1 from yakri_private.staff_push_devices where id=device) then raise exception 'revoked_staff_cannot_disable'; end if;
 update yakri_private.pharmacist_access set revoked_at=null where user_id=actor;
 device:=public.register_staff_push_device(ph,installation,'fcm',token,true,actor);
 -- Exercise the 100-device per-pharmacy cap with synthetic rows, without calling providers.
 insert into yakri_private.staff_push_devices(owner_id,session_id,pharmacy_id,installation_id,provider,token_cipher,token_mac)
 select outsider,osid,ph,gen_random_uuid(),'fcm',decode('01','hex'),extensions.digest(gen_random_uuid()::text,'sha256') from generate_series(1,99);
 second:=public.register_staff_push_device(ph,installation,'fcm',token,true,actor);
 if second<>device then raise exception 'existing_device_refresh_denied_at_capacity'; end if;
 failed:=false; begin perform public.register_staff_push_device(ph,gen_random_uuid(),'fcm','synthetic-over-limit-token',true,actor); exception when program_limit_exceeded then failed:=true; end;
 if not failed then raise exception 'pharmacy_device_cap_bypassed'; end if;
 delete from auth.sessions where id=sid;
 if exists(select 1 from yakri_private.staff_push_devices where id=device) then raise exception 'session_delete_not_cascaded'; end if;
 if has_table_privilege('authenticated','yakri_private.staff_push_devices','select') or has_function_privilege('anon','public.register_staff_push_device(uuid,uuid,text,text,boolean,uuid)','execute') then raise exception 'direct_access_leak'; end if;
end; $$;
select 'push token consent, encryption, session, scopes, ownership, revocation and cleanup passed' as verification;
