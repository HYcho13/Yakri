-- Administrator-run verification. Synthetic records and role grants roll back.
begin;
insert into public.medicines(product_code,display_name,data_source,data_source_version) values
('__yakri_verify_a__','검증 약 A','test fixture','identity regression'),
('__yakri_verify_b__','검증 약 B','test fixture','identity regression');

select set_config('yakri.test.patient',(select id::text from public.profiles where deleted_at is null order by created_at limit 1),true);
select set_config('yakri.test.operator',(select id::text from public.profiles where deleted_at is null and id<>current_setting('yakri.test.patient')::uuid order by created_at limit 1),true);
insert into public.demo_pharmacy_operators(user_id) values(current_setting('yakri.test.operator')::uuid) on conflict(user_id) do update set revoked_at=null;
insert into public.demo_inquiries(patient_id,pharmacy_id,pharmacy_name,medicine_items,radius_meters)
select current_setting('yakri.test.patient')::uuid,id,'검증용 약국','[{"displayName":"검증 약 A","productCode":"__yakri_verify_a__"},{"displayName":"검증 약 B","productCode":"__yakri_verify_b__"}]',1000 from public.pharmacies limit 1;
select set_config('yakri.test.inquiry',(select id::text from public.demo_inquiries where pharmacy_name='검증용 약국' order by created_at desc limit 1),true);
select set_config('request.jwt.claim.sub',current_setting('yakri.test.patient'),true);
select public.record_staff_business_verification((select email from auth.users where id=current_setting('yakri.test.patient')::uuid),(select id from public.pharmacies limit 1),'1234567890');
set local role authenticated;
do $$ declare denied boolean:=false; ctx jsonb; begin
 begin perform public.list_demo_operator_pharmacies(); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'patient got operator access'; end if;
 denied:=false;
 begin perform public.submit_staff_registration((select display_name from public.pharmacies limit 1),(select address from public.pharmacies limit 1),'pharmacist_license','12345678',false); exception when invalid_parameter_value then denied:=true; end;
 if not denied then raise exception 'proof accepted without consent'; end if;
 perform public.submit_staff_registration((select display_name from public.pharmacies limit 1),(select address from public.pharmacies limit 1),'pharmacist_license','12345678',true);
 ctx:=public.get_staff_account_context();
 if ctx->>'can_respond'<>'false' or ctx->'registration'->>'status'<>'pending' or ctx->'registration'->>'credential_last4'<>'5678' or ctx::text like '%12345678%' then raise exception 'registration masking or permissions failed'; end if;
 perform set_config('request.jwt.claim.sub',current_setting('yakri.test.operator'),true);
 if (select count(*) from public.demo_inquiries where id=current_setting('yakri.test.inquiry')::uuid)<>0 then raise exception 'operator direct SELECT leaked patient rows'; end if;
 if exists(select 1 from jsonb_array_elements(public.list_demo_operator_inquiries((select pharmacy_id from public.list_demo_operator_pharmacies() where display_name='검증용 약국' limit 1))) v where v ? 'patient_id') then raise exception 'operator RPC leaked patient identity'; end if;
 denied:=false;
 begin perform public.respond_demo_inquiry(current_setting('yakri.test.inquiry')::uuid,'[{"item_position":0,"status":"available"}]'); exception when invalid_parameter_value then denied:=true; end;
 if not denied then raise exception 'partial response accepted'; end if;
 denied:=false;
 begin perform public.respond_demo_inquiry(current_setting('yakri.test.inquiry')::uuid,'[{"item_position":0,"status":"available"},{"item_position":0,"status":"checking"}]'); exception when invalid_parameter_value then denied:=true; end;
 if not denied then raise exception 'duplicate response accepted'; end if;
 denied:=false;
 begin perform public.respond_demo_inquiry(current_setting('yakri.test.inquiry')::uuid,'[{"item_position":0,"status":"available","patientName":"private"},{"item_position":1,"status":"checking"}]'); exception when invalid_parameter_value then denied:=true; end;
 if not denied then raise exception 'unknown fields accepted'; end if;
 perform public.receive_demo_operator_inquiry(current_setting('yakri.test.inquiry')::uuid);
 perform public.respond_demo_inquiry(current_setting('yakri.test.inquiry')::uuid,'[{"item_position":1,"status":"checking"},{"item_position":0,"status":"available"}]');
 perform set_config('request.jwt.claim.sub',current_setting('yakri.test.patient'),true);
 if not exists(select 1 from public.demo_inquiries where id=current_setting('yakri.test.inquiry')::uuid and status='responded' and response_items->0->>'displayName'='검증 약 A' and response_items->1->>'status'='checking' and response_expires_at=responded_at+interval '10 minutes') then raise exception 'patient response propagation failed'; end if;
 if (select count(*) from public.staff_registration_requests)<>1 then raise exception 'request ownership failed'; end if;
end $$;
reset role;
do $$ begin
 if not exists(select 1 from yakri_private.staff_registration_proofs p join public.staff_registration_requests r on r.id=p.request_id where r.user_id=current_setting('yakri.test.patient')::uuid and extensions.pgp_sym_decrypt(p.credential_ciphertext,(select decrypted_secret from vault.decrypted_secrets where name='yakri_staff_proof_key'))='12345678' and p.credential_ciphertext<>convert_to('12345678','UTF8')) then raise exception 'encrypted proof storage failed'; end if;
 if has_schema_privilege('authenticated','yakri_private','USAGE') or has_table_privilege('authenticated','yakri_private.staff_registration_proofs','SELECT') or has_table_privilege('authenticated','public.staff_registration_requests','UPDATE') or has_table_privilege('authenticated','public.demo_pharmacy_operators','INSERT') then raise exception 'unsafe grants'; end if;
end $$;
update public.demo_inquiries set status='cancelled' where id=current_setting('yakri.test.inquiry')::uuid;
select set_config('request.jwt.claim.sub',current_setting('yakri.test.operator'),true);
set local role authenticated;
do $$ declare denied boolean:=false; begin
 begin perform public.respond_demo_inquiry(current_setting('yakri.test.inquiry')::uuid,'[{"item_position":0,"status":"available"},{"item_position":1,"status":"checking"}]'); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'cancelled response accepted'; end if;
end $$;
reset role;
update public.demo_inquiries set status='queued',expires_at=now()-interval '1 minute' where id=current_setting('yakri.test.inquiry')::uuid;
set local role authenticated;
do $$ declare denied boolean:=false; begin
 begin perform public.receive_demo_operator_inquiry(current_setting('yakri.test.inquiry')::uuid); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'expired receipt accepted'; end if;
end $$;
reset role;
update public.demo_pharmacy_operators set revoked_at=now() where user_id=current_setting('yakri.test.operator')::uuid;
set local role authenticated;
do $$ declare denied boolean:=false; begin
 begin perform public.list_demo_operator_pharmacies(); exception when insufficient_privilege then denied:=true; end;
 if not denied then raise exception 'revoked operator accepted'; end if;
end $$;
reset role;
rollback;
select 'PASS: operator authorization, patient response, item validation, masking/encryption/consent, ownership, cancellation/expiry/revocation; all fixtures rolled back' as verification;
